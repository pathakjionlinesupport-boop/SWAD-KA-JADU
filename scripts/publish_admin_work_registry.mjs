import fs from 'node:fs';
import crypto from 'node:crypto';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';

const summary = (process.env.GEMINI_SUMMARY || '').trim();
const outcome = process.env.GEMINI_OUTCOME || 'unknown';
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
const serviceAccountRaw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!serviceAccountRaw) throw new Error('FIREBASE_SERVICE_ACCOUNT_SWAD_KA_JADU secret missing; registry was not modified.');
let serviceAccount;
try { serviceAccount = JSON.parse(serviceAccountRaw); }
catch { try { serviceAccount = JSON.parse(Buffer.from(serviceAccountRaw, 'base64').toString('utf8')); } catch { throw new Error('Firebase service account secret is neither JSON nor valid base64 JSON; registry was not modified.'); } }
if (serviceAccount.project_id !== projectId) throw new Error('Firebase service account project_id does not match ' + projectId + '; registry was not modified.');

function parseTasks(raw) {
  const candidates = [raw, raw.match(/```(?:json)?\s*([\s\S]*?)\s*```/)?.[1]];
  for (const candidate of candidates) {
    if (!candidate) continue;
    const start = candidate.indexOf('{'), end = candidate.lastIndexOf('}');
    if (start < 0 || end <= start) continue;
    try {
      const parsed = JSON.parse(candidate.slice(start, end + 1));
      if (Array.isArray(parsed.tasks)) return parsed.tasks;
    } catch {}
  }
  return [];
}

const allFiles = [];
function walk(dir) {
  for (const entry of fs.readdirSync(dir, {withFileTypes:true})) {
    if (['.git','build','.dart_tool','node_modules'].includes(entry.name)) continue;
    const p = dir + '/' + entry.name;
    if (entry.isDirectory()) walk(p);
    else allFiles.push(p.replace(/^\.\//,''));
  }
}
walk('.');
const sourceFiles = allFiles.filter(p => /^(lib|cloudflare|functions|android|test|docs|\.github|firestore)/.test(p));
let tasks = parseTasks(summary).filter(t =>
  t && typeof t.title === 'string' && t.title.trim() &&
  ['Gemini','रजिया','Admin'].includes(t.owner) &&
  Array.isArray(t.sourcePaths) && t.sourcePaths.some(p => typeof p === 'string' && fs.existsSync(p) && fs.statSync(p).isFile())
).slice(0,80);

let source = 'admin-gemini-daily-audit';
if (!tasks.length) {
  source = 'free-local-fallback';
  const groups = [
    {title:'Flutter screens/routes/buttons का exception और input-validation audit',owner:'Gemini',paths:sourceFiles.filter(p=>p.startsWith('lib/screens/')).slice(0,40)},
    {title:'Services, models और async/state flows का duplicate तथा failure-path audit',owner:'Gemini',paths:sourceFiles.filter(p=>p.startsWith('lib/services/')||p.startsWith('lib/models/')).slice(0,40)},
    {title:'Firestore rules, indexes और Admin/customer data-boundary verification',owner:'रजिया',paths:sourceFiles.filter(p=>p.includes('firestore')||p.includes('firebase')||p.includes('cloudflare/')) .slice(0,40)},
    {title:'Android build, app permissions और release configuration का audit',owner:'Gemini',paths:sourceFiles.filter(p=>p.startsWith('android/')||p.startsWith('.github/workflows/')).slice(0,40)},
    {title:'सातों सेवाओं का फोन पर वास्तविक UI और navigation परीक्षण',owner:'Admin',paths:sourceFiles.filter(p=>p.startsWith('lib/screens/')).slice(0,40)}
  ];
  tasks = groups.filter(g=>g.paths.length).map(g=>({
    title:g.title, details:'Gemini API quota/response उपलब्ध न होने पर free local repository inventory से बनाया गया coverage task। यह प्रमाणित defect नहीं है; वास्तविक file review और निष्कर्ष अभी बाकी हैं।',
    owner:g.owner,status:'pending',reason:outcome==='success'?'Gemini output schema invalid; local fallback used':'Gemini unavailable ('+outcome+'); local fallback used',
    sourcePaths:g.paths,evidence:'',priority:'medium',permissionRequired:g.owner==='Admin',
    risk:'Audit-only; कोई app data या production setting नहीं बदलेगी.'
  }));
}
if (!tasks.length) throw new Error('Repository में audit के लिए source files नहीं मिलीं; registry untouched.');

initializeApp({credential:cert(serviceAccount),projectId});
const db=getFirestore();
const now=FieldValue.serverTimestamp();
const batchLimit=400;
const existingRegistry=await db.collection('adminWorkRegistry').get();
const normalizeTitle=value=>String(value||'').toLowerCase().replace(/[^\\p{L}\\p{N}]+/gu,' ').trim().replace(/\\s+/g,' ');
let created=0, refreshed=0;
for(let offset=0;offset<tasks.length;offset+=batchLimit) {
  const batch=db.batch();
  for(const task of tasks.slice(offset,offset+batchLimit)) {
    const paths=[...new Set(task.sourcePaths.filter(p=>typeof p==='string'&&fs.existsSync(p)&&fs.statSync(p).isFile()))].slice(0,60);
    const matching=existingRegistry.docs.find(item=>normalizeTitle(item.data().title)===normalizeTitle(task.title));
    const stable=matching?.id || crypto.createHash('sha256').update(task.owner+'|'+normalizeTitle(task.title)+'|'+paths.join('|')).digest('hex').slice(0,32);
    const ref=db.collection('adminWorkRegistry').doc(stable);
    const snap=matching || await ref.get();
    const old=snap.exists?snap.data():{};
    const preserveStatus=['running','blocked'].includes(old.status) || (old.status==='done' && typeof old.evidence==='string' && old.evidence.trim().length>0);
    const status=preserveStatus?old.status:'pending';
    const payload={
      taskId:stable,title:task.title.trim().slice(0,180),
      details:String(task.details||'').slice(0,3000),
      owner:preserveStatus?(old.owner||task.owner):task.owner,status,
      reason:preserveStatus?String(old.reason||'').slice(0,2000):String(task.reason||'').slice(0,2000),
      attempts:Array.isArray(old.attempts)?old.attempts.slice(-30):[],
      evidence:typeof old.evidence==='string'?old.evidence.slice(0,3000):'',
      createdAt:old.createdAt||Timestamp.now(),
      updatedAt:now,
      sourcePaths:paths,
      priority:['high','medium','low'].includes(task.priority)?task.priority:'medium',
      permissionRequired:task.permissionRequired===true,
      risk:String(task.risk||'').slice(0,1000),
      auditSource:source,
      auditDate:new Date().toISOString().slice(0,10),
      auditModel:source==='admin-gemini-daily-audit'?'gemini-3.5-flash-lite':'local-fallback'
    };
    if(old.firstBlockedAt) payload.firstBlockedAt=old.firstBlockedAt;
    if(old.lastTriedAt) payload.lastTriedAt=old.lastTriedAt;
    if(typeof old.repeatReasonCount==='number') payload.repeatReasonCount=old.repeatReasonCount;
    batch.set(ref,payload,{merge:true});
    if(snap.exists) refreshed++; else created++;
  }
  await batch.commit();
}
const published=await db.collection('adminWorkRegistry').where('auditDate','==',new Date().toISOString().slice(0,10)).get();
if(published.empty) throw new Error('Firestore read-back returned no tasks; publish verification failed.');
const counts={Gemini:0,'रजिया':0,Admin:0}; for(const task of tasks) counts[task.owner]++;
console.log(JSON.stringify({source,total:tasks.length,owners:counts,created,refreshed,readBack:published.size,geminiOutcome:outcome}));
