import crypto from 'node:crypto';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, Timestamp, GeoPoint, DocumentReference } from 'firebase-admin/firestore';

const expectedCount = Number(process.env.EXPECTED_REGISTRY_COUNT || '468');
const rawAccount = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!rawAccount) throw new Error('The existing Firebase service-account secret is missing; no backup was written.');
let account;
try { account = JSON.parse(rawAccount); }
catch { account = JSON.parse(Buffer.from(rawAccount, 'base64').toString('utf8')); }
if (account.project_id !== (process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu')) {
  throw new Error('Firebase project mismatch; no backup was written.');
}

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
const norm = v => String(v || '').normalize('NFKC').toLocaleLowerCase('en').replace(/[^\\p{L}\\p{N}]+/gu,' ').trim().replace(/\\s+/g,' ');
const paths = d => [...new Set((Array.isArray(d.sourcePaths) ? d.sourcePaths : []).map(x => String(x).replace(/\\\\/g,'/').toLowerCase()))].sort();
const overlap = (a,b) => { const A=new Set(a),B=new Set(b); if(!A.size||!B.size)return 0; let n=0; for(const x of A)if(B.has(x))n++; return n/Math.min(A.size,B.size); };
const titleVariants = d => [...new Set([d.title,...(Array.isArray(d.identityTitles)?d.identityTitles:[]),...(Array.isArray(d.titleAliases)?d.titleAliases:[])].map(norm).filter(Boolean))];
const pathVariants = d => [...new Set([...paths(d),...(Array.isArray(d.identityPaths)?d.identityPaths:[]),...(Array.isArray(d.sourcePathAliases)?d.sourcePathAliases:[])].map(x=>String(x).replace(/\\\\/g,'/').toLowerCase()))];
const sameWork = (a,b) => {
  const A=titleVariants(a), B=titleVariants(b);
  if(A.some(x=>B.includes(x))) return true;
  const pa=pathVariants(a), pb=pathVariants(b), pathScore=overlap(pa,pb);
  if(pathScore<0.35) return false;
  const ta=new Set(A.join(' ').split(' ').filter(x=>x.length>2));
  const tb=new Set(B.join(' ').split(' ').filter(x=>x.length>2));
  if(!ta.size||!tb.size)return false;
  let common=0;for(const token of ta)if(tb.has(token))common++;
  return common/(ta.size+tb.size-common)>=0.8;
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
const sha256 = value => crypto.createHash('sha256').update(value).digest('hex');
function stable(value) {
  if (Array.isArray(value)) return value.map(stable);
  if (value && typeof value === 'object') {
    return Object.fromEntries(Object.keys(value).sort().map(key => [key, stable(value[key])]));
  }
  return value;
}
function splitByBytes(items, maxBytes) {
  const chunks=[]; let current=[]; let size=2;
  for (const item of items) {
    const itemSize=Buffer.byteLength(JSON.stringify(item))+1;
    if (itemSize>maxBytes) throw new Error('A single backup item exceeds the safe Firestore chunk size.');
    if (current.length && size+itemSize>maxBytes) { chunks.push(current); current=[]; size=2; }
    current.push(item); size+=itemSize;
  }
  if(current.length) chunks.push(current);
  return chunks;
}
function splitText(text, maxChars=180000) {
  const chunks=[];
  for(let i=0;i<text.length;i+=maxChars) chunks.push(text.slice(i,i+maxChars));
  return chunks.length ? chunks : [''];
}

initializeApp({credential:cert(account),projectId:account.project_id});
const db=getFirestore();
const snap=await db.collection('adminWorkRegistry').get();
const records=snap.docs.map(doc=>({documentId:doc.id, data:encode(doc.data())}));
if(records.length!==expectedCount) {
  throw new Error('COUNT_MISMATCH: expected '+expectedCount+', received '+records.length+'. No backup was marked complete; no source record was changed.');
}
const exportedAt=new Date().toISOString();
const canonical=JSON.stringify(stable({collection:'adminWorkRegistry',projectId:account.project_id,exportedAt,count:records.length,records}));
const digest=sha256(canonical);

const parent=records.map((_,i)=>i);
const root=i=>{while(parent[i]!==i){parent[i]=parent[parent[i]];i=parent[i];}return i;};
for(let i=0;i<records.length;i++)for(let j=i+1;j<records.length;j++){
  if(sameWork(records[i].data,records[j].data)){const a=root(i),b=root(j);if(a!==b)parent[b]=a;}
}
const groups=new Map();
for(let i=0;i<records.length;i++){const k=root(i);if(!groups.has(k))groups.set(k,[]);groups.get(k).push(records[i]);}
const groupReports=[...groups.entries()].map(([key,items])=>{
  const ranked=[...items].sort((a,b)=>score(b.data)-score(a.data)||timeValue(a.data.createdAt)-timeValue(b.data.createdAt)||a.documentId.localeCompare(b.documentId));
  const original=ranked[0];
  return {group:key,count:items.length,original:{documentId:original.documentId,title:original.data.title||'',status:original.data.status||'unknown',evidence:original.data.evidence||'',attemptCount:history(original.data).length,createdAt:encode(original.data.createdAt),reason:'Suggested only: verified completion evidence first, then history/attempt count, then earliest creation date. No record was changed.'},duplicateCandidates:ranked.slice(1).map(x=>({documentId:x.documentId,title:x.data.title||'',status:x.data.status||'unknown',attemptCount:history(x.data).length}))};
});
const duplicateGroups=groupReports.filter(group=>group.count>1);
const duplicateCandidateCount=duplicateGroups.reduce((n,group)=>n+group.duplicateCandidates.length,0);
const uniqueOriginals=groupReports.map(group=>group.original);
const nonActionable=uniqueOriginals.filter(r=>r.status==='done' && String(r.evidence||'').trim().length>=12).map(r=>({documentId:r.documentId,title:r.title||'',reason:'Suggested unique original is marked done with evidence; Admin must review whether it should remain in the active list.'}));
const ownerReport=records.map(r=>({documentId:r.documentId,title:r.data.title||'',owner:r.data.owner||'Admin',reason:String(r.data.ownerReason||r.data.assignmentReason||r.data.reason||'').trim() || 'No explicit assignment reason is recorded; Admin review required.',geminiBlockReason:r.data.owner==='Gemini'?'':String(r.data.geminiBlockReason||r.data.risk||'').trim() || 'No specific reason Gemini cannot do this is recorded; do not reassign automatically.'}));
const countOwners=list=>list.reduce((counts,item)=>{const owner=item.owner||'Admin';counts[owner]=(counts[owner]||0)+1;return counts;},{});
const ownerRecordCounts=countOwners(ownerReport);
const uniqueOwnerCounts=countOwners(uniqueOriginals.map(item=>({owner:item.data.owner||'Admin'})));
const report={schemaVersion:1,collection:'adminWorkRegistry',expectedCount,backupCount:records.length,backupSha256:digest,exportedAt,uniqueWorkCount:groupReports.length,groupsFound:duplicateGroups.length,duplicateCandidates:duplicateCandidateCount,ownerRecordCounts,uniqueOwnerCounts,groups:duplicateGroups,nonActionableCandidates:nonActionable,ownerAssignments:ownerReport,deletionPerformed:false,warning:'Grouping uses explicit title aliases, normalized exact titles, or high title similarity plus overlapping source paths. Candidate originals are suggestions only. Admin must review every group; no record is deleted or modified.'};
const reportText=JSON.stringify(report,null,2);
const reportHash=sha256(reportText);
const recordChunks=splitByBytes(records,300000);
const reportChunks=splitText(reportText);
const backupId=exportedAt.replace(/[:.]/g,'-')+'-'+digest.slice(0,12);
const backupRef=db.collection('adminWorkRegistryBackups').doc(backupId);
const metadata={
  backupId,sourceCollection:'adminWorkRegistry',projectId:account.project_id,
  expectedCount,backupCount:records.length,backupSha256:digest,
  reportSha256:reportHash,recordChunkCount:recordChunks.length,reportChunkCount:reportChunks.length,
  uniqueWorkCount:report.uniqueWorkCount,groupsFound:report.groupsFound,duplicateCandidates:report.duplicateCandidates,ownerRecordCounts:report.ownerRecordCounts,uniqueOwnerCounts:report.uniqueOwnerCounts,
  completedWorkCandidates:nonActionable.length,ownerAssignments:ownerReport.length,
  exportedAt,status:'writing',schemaVersion:1,createdAt:Timestamp.now()
};
await backupRef.create(metadata);

async function writeChunks(collectionName, chunks, contentKey) {
  for(let offset=0;offset<chunks.length;offset+=400) {
    const batch=db.batch();
    const end=Math.min(offset+400,chunks.length);
    for(let i=offset;i<end;i++) {
      const chunk=chunks[i];
      const serialized=contentKey==='records' ? JSON.stringify(stable(chunk)) : chunk;
      batch.create(backupRef.collection(collectionName).doc(String(i).padStart(4,'0')),{
        chunkIndex:i,
        ...(contentKey==='records'?{recordCount:chunk.length}:{}),
        [contentKey]:chunk,sha256:sha256(serialized),createdAt:Timestamp.now()
      });
    }
    await batch.commit();
  }
}
await writeChunks('recordChunks',recordChunks,'records');
await writeChunks('reportChunks',reportChunks,'content');

const storedRecordChunks=await backupRef.collection('recordChunks').orderBy('chunkIndex').get();
const restoredRecords=storedRecordChunks.docs.flatMap(doc=>doc.data().records||[]);
const verifyCanonical=JSON.stringify(stable({collection:'adminWorkRegistry',projectId:account.project_id,exportedAt,count:restoredRecords.length,records:restoredRecords}));
const chunkChecksumsValid=storedRecordChunks.docs.every(doc=>sha256(JSON.stringify(stable(doc.data().records||[])))===doc.data().sha256);
if(restoredRecords.length!==records.length||sha256(verifyCanonical)!==digest||!chunkChecksumsValid) {
  throw new Error('Permanent Firestore backup read-back/checksum verification failed; backup remains marked writing.');
}
const storedReportChunks=await backupRef.collection('reportChunks').orderBy('chunkIndex').get();
const restoredReport=storedReportChunks.docs.map(doc=>doc.data().content||'').join('');
if(storedReportChunks.size!==reportChunks.length||sha256(restoredReport)!==reportHash) {
  throw new Error('Permanent review report read-back/checksum verification failed; backup remains marked writing.');
}
await backupRef.update({status:'complete',verifiedAt:Timestamp.now(),verifiedRecordCount:restoredRecords.length,verifiedReportSha256:sha256(restoredReport)});
console.log(JSON.stringify({
  backupLocation:'Firestore/adminWorkRegistryBackups/'+backupId,
  backupCount:records.length,expectedCount,backupSha256:digest,
  recordChunkCount:recordChunks.length,reportChunkCount:reportChunks.length,
  reportSha256:reportHash,readAfterWriteVerified:true,
  groupsFound:groupReports.length,duplicateCandidates:report.duplicateCandidates,
  nonActionableCandidates:nonActionable.length,ownerAssignments:ownerReport.length,
  retention:'permanent until Admin explicitly authorizes removal',deletionPerformed:false
},null,2));
