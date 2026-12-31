import crypto from 'node:crypto';
import fs from 'node:fs';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, Timestamp, GeoPoint, DocumentReference } from 'firebase-admin/firestore';

const expectedCount = Number(process.env.EXPECTED_REGISTRY_COUNT || '468');
const rawAccount = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
const keyRaw = process.env.ADMIN_REGISTRY_BACKUP_KEY || '';
if (!rawAccount || !keyRaw) throw new Error('Required Admin backup secrets are missing; no export performed.');
let account;
try { account = JSON.parse(rawAccount); }
catch { account = JSON.parse(Buffer.from(rawAccount, 'base64').toString('utf8')); }
if (account.project_id !== (process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu')) throw new Error('Firebase project mismatch.');
const key = Buffer.from(keyRaw, 'base64');
if (key.length !== 32) throw new Error('ADMIN_REGISTRY_BACKUP_KEY must be base64 for exactly 32 random bytes.');

function encode(value) {
  if (value instanceof Timestamp) return { __type: 'FirestoreTimestamp', seconds: value.seconds, nanoseconds: value.nanoseconds };
  if (value instanceof Date) return { __type: 'Date', value: value.toISOString() };
  if (value instanceof GeoPoint) return { __type: 'GeoPoint', latitude: value.latitude, longitude: value.longitude };
  if (value instanceof DocumentReference) return { __type: 'DocumentReference', path: value.path };
  if (Buffer.isBuffer(value)) return { __type: 'Bytes', base64: value.toString('base64') };
  if (Array.isArray(value)) return value.map(encode);
  if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([k,v]) => [k, encode(v)]));
  return value;
}
const norm = v => String(v || '').normalize('NFKC').toLocaleLowerCase('en').replace(/[^\p{L}\p{N}]+/gu,' ').trim().replace(/\s+/g,' ');
const paths = d => [...new Set((Array.isArray(d.sourcePaths) ? d.sourcePaths : []).map(x => String(x).replace(/\\/g,'/').toLowerCase()))].sort();
const overlap = (a,b) => { const A=new Set(a),B=new Set(b); if(!A.size||!B.size)return 0; let n=0; for(const x of A)if(B.has(x))n++; return n/Math.min(A.size,B.size); };
const groupKey = d => {
  const explicit = d.duplicateGroupId || d.workGroupId || d.canonicalWorkId;
  if (explicit) return 'explicit:'+String(explicit);
  const title=norm(d.title);
  const p=paths(d);
  return title ? 'title:'+title : 'record:'+String(d.taskId||'');
};
const timeValue = v => {
  if (v && typeof v.toDate === 'function') return v.toDate().getTime();
  if (v && v.__type === 'FirestoreTimestamp') return Number(v.seconds)*1000 + Math.floor(Number(v.nanoseconds||0)/1e6);
  if (v && v.__type === 'Date') return Date.parse(v.value);
  if (v instanceof Date) return v.getTime();
  const n=Date.parse(v); return Number.isFinite(n)?n:Number.MAX_SAFE_INTEGER;
};
const history = d => Array.isArray(d.attempts) ? d.attempts : [];
const score = d => {
  const verifiedDone = d.status === 'done' && String(d.evidence||'').trim().length >= 12 ? 100000 : 0;
  return verifiedDone + history(d).length*100 + (String(d.evidence||'').trim()?20:0) + (d.createdAt ? 1:0);
};
initializeApp({credential:cert(account),projectId:account.project_id});
const db=getFirestore();
const snap=await db.collection('adminWorkRegistry').get();
const records=snap.docs.map(doc=>({documentId:doc.id, data:encode(doc.data())}));
if(records.length!==expectedCount) throw new Error('COUNT_MISMATCH: expected '+expectedCount+', received '+records.length+'. Backup report withheld; no deletion path exists.');
const canonical=JSON.stringify({collection:'adminWorkRegistry',projectId:account.project_id,exportedAt:new Date().toISOString(),count:records.length,records});
const digest=crypto.createHash('sha256').update(canonical).digest('hex');
const iv=crypto.randomBytes(12), cipher=crypto.createCipheriv('aes-256-gcm',key,iv);
const encrypted=Buffer.concat([cipher.update(canonical,'utf8'),cipher.final()]);
const tag=cipher.getAuthTag();
const encryptedEnvelope=Buffer.concat([Buffer.from('SEVA-REGISTRY-BACKUP-V1\n'),iv,tag,encrypted]);
fs.writeFileSync('admin-work-registry-backup.enc',encryptedEnvelope,{flag:'wx'});
const verify=fs.readFileSync('admin-work-registry-backup.enc');
if(!verify.equals(encryptedEnvelope)) throw new Error('Encrypted backup read-after-write verification failed.');
const groups=new Map();
for(const r of records){const d=r.data;const k=groupKey(d);if(!groups.has(k))groups.set(k,[]);groups.get(k).push(r);}
const groupReports=[...groups.entries()].map(([key,items])=>{
  const ranked=[...items].sort((a,b)=>score(b.data)-score(a.data)||timeValue(a.data.createdAt)-timeValue(b.data.createdAt)||a.documentId.localeCompare(b.documentId));
  const original=ranked[0];
  return {group:key,count:items.length,original:{documentId:original.documentId,title:original.data.title||'',status:original.data.status||'अज्ञात',evidence:original.data.evidence||'',attemptCount:history(original.data).length,createdAt:encode(original.data.createdAt),reason:'सबसे पहले प्रमाणित पूरा काम; फिर इतिहास/प्रयासों की संख्या; बराबरी पर पुरानी तारीख। यह केवल समीक्षा-सुझाव है, कोई रिकॉर्ड नहीं बदला।'},duplicateCandidates:ranked.slice(1).map(x=>({documentId:x.documentId,title:x.data.title||'',status:x.data.status||'अज्ञात',attemptCount:history(x.data).length}))};
});
const nonActionable=records.filter(r=>r.data.status==='done' && String(r.data.evidence||'').trim().length>=12).map(r=>({documentId:r.documentId,title:r.data.title||'',reason:'पूरा दर्ज है और प्रमाण मौजूद है; बाकी दिखना चाहिए या नहीं Admin समीक्षा करे.'}));
const ownerReport=records.map(r=>({documentId:r.documentId,title:r.data.title||'',owner:r.data.owner||'Admin',reason:String(r.data.ownerReason||r.data.assignmentReason||r.data.reason||'').trim() || (r.data.owner==='Gemini'?'रिकॉर्ड में अलग कारण नहीं; जिम्मेदारी Gemini दर्ज है।':'रिकॉर्ड में जिम्मेदारी बदलने का ठोस कारण दर्ज नहीं; Admin समीक्षा जरूरी।'),geminiBlockReason:r.data.owner==='Gemini'?'':String(r.data.geminiBlockReason||r.data.risk||'').trim() || 'Gemini न कर सकने का ठोस कारण रिकॉर्ड में नहीं मिला; जिम्मेदारी बदलने की सिफारिश नहीं।'}));
const report={schemaVersion:1,collection:'adminWorkRegistry',expectedCount,backupCount:records.length,backupSha256:digest,encryptedBackupFile:'admin-work-registry-backup.enc',backupReadAfterWriteVerified:true,groupsFound:groupReports.length,duplicateCandidates:groupReports.reduce((n,g)=>n+g.duplicateCandidates.length,0),groups:groupReports,nonActionableCandidates:nonActionable,ownerAssignments:ownerReport,deletionPerformed:false,warning:'Grouping uses explicit group identity where present, otherwise normalized exact title. Candidate originals are suggestions scored by verified completion evidence, history count, then oldest creation date. No record is deleted or modified. Admin must review every group; ambiguous near-duplicates are not auto-merged.'};
fs.writeFileSync('admin-work-registry-review.json',JSON.stringify(report,null,2)+'\n',{flag:'wx'});
const reportBytes=fs.readFileSync('admin-work-registry-review.json');
const reportHash=crypto.createHash('sha256').update(reportBytes).digest('hex');
console.log(JSON.stringify({backupCount:records.length,expectedCount,backupSha256:digest,encryptedBytes:encryptedEnvelope.length,backupReadAfterWriteVerified:true,reportSha256:reportHash,groupsFound:groupReports.length,duplicateCandidates:report.duplicateCandidates,nonActionableCandidates:nonActionable.length,ownerAssignments:ownerReport.length,deletionPerformed:false},null,2));
