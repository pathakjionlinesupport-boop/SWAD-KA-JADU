import fs from 'node:fs';
import crypto from 'node:crypto';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';

const summary = (process.env.GEMINI_SUMMARY || '').trim();
const outcome = process.env.GEMINI_OUTCOME || 'unknown';
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
const serviceAccountRaw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
const runId = process.env.GITHUB_RUN_ID || 'manual';
const runAttempt = process.env.GITHUB_RUN_ATTEMPT || '1';
if (!serviceAccountRaw) throw new Error('Firebase service account secret missing; registry was not modified.');
let serviceAccount;
try { serviceAccount = JSON.parse(serviceAccountRaw); }
catch { try { serviceAccount = JSON.parse(Buffer.from(serviceAccountRaw, 'base64').toString('utf8')); } catch { throw new Error('Firebase service account secret is invalid; registry was not modified.'); } }
if (serviceAccount.project_id !== projectId) throw new Error('Firebase service account project mismatch; registry was not modified.');

function parseTasks(raw) {
  const candidates = [raw, raw.match(/```(?:json)?\s*([\s\S]*?)\s*```/)?.[1]];
  for (const candidate of candidates) {
    if (!candidate) continue;
    const start = candidate.indexOf('{'), end = candidate.lastIndexOf('}');
    if (start < 0 || end <= start) continue;
    try { const parsed = JSON.parse(candidate.slice(start, end + 1)); if (Array.isArray(parsed.tasks)) return parsed.tasks; } catch {}
  }
  return [];
}
const allFiles = [];
function walk(dir) {
  for (const entry of fs.readdirSync(dir, {withFileTypes:true})) {
    if (['.git','build','.dart_tool','node_modules'].includes(entry.name)) continue;
    const p = dir + '/' + entry.name;
    if (entry.isDirectory()) walk(p); else allFiles.push(p.replace(/^\.\//,''));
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
    {title:'Firestore rules, indexes और Admin/customer data-boundary verification',owner:'रजिया',paths:sourceFiles.filter(p=>p.includes('firestore')||p.includes('firebase')||p.includes('cloudflare/')).slice(0,40)},
    {title:'Android build, app permissions और release configuration का audit',owner:'Gemini',paths:sourceFiles.filter(p=>p.startsWith('android/')||p.startsWith('.github/workflows/')).slice(0,40)},
    {title:'सातों सेवाओं का फोन पर वास्तविक UI और navigation परीक्षण',owner:'Admin',paths:sourceFiles.filter(p=>p.startsWith('lib/screens/')).slice(0,40)}
  ];
  tasks = groups.filter(g=>g.paths.length).map(g=>({title:g.title,details:'Free local inventory coverage task; not a confirmed defect.',owner:g.owner,status:'pending',reason:'Gemini unavailable or invalid output ('+outcome+'); local fallback used',sourcePaths:g.paths,evidence:'',priority:'medium',permissionRequired:g.owner==='Admin',risk:'Audit-only; no production setting changes.'}));
}
if (!tasks.length) throw new Error('No valid repository audit tasks; registry untouched.');

const norm = value => String(value||'').toLocaleLowerCase('en').normalize('NFKC')
  .replace(/[^\p{L}\p{N}]+/gu,' ').trim().replace(/\s+/g,' ');
const stopWords=new Set(['and','the','for','with','from','into','onto','on','of','to','in','a','an','audit','verification','verify','review','check']);
const synonyms={routing:'route',navigation:'route',routes:'route',suite:'test',unit:'test',widget:'test',tests:'test',handover:'protocol',context:'protocol',lifecycle:'workflow',accept:'action',reject:'action',trail:'audit'};
const tokens = value => new Set(norm(value).split(' ').filter(x=>x.length>2 && !stopWords.has(x)).map(x=>{
  const stem=x.length>4 && x.endsWith('s')?x.slice(0,-1):x;
  return synonyms[stem]||stem;
}));
const titleSimilarity = (a,b) => {
  const A=tokens(a), B=tokens(b); if(!A.size || !B.size) return 0;
  let n=0; for(const x of A) if(B.has(x)) n++;
  return n/(A.size+B.size-n);
};
const pathSet = value => new Set((Array.isArray(value)?value:[]).map(x=>String(x).replace(/^\.\//,'').replace(/\\/g,'/').toLowerCase()).filter(Boolean));
const pathOverlap = (a,b) => {
  const A=pathSet(a), B=pathSet(b); if(!A.size || !B.size) return 0;
  let n=0; for(const x of A) if(B.has(x)) n++;
  return n/Math.min(A.size,B.size);
};
const classifyTitleWorkstream=value=>{
  const t=norm(value||'');
  if(/flutter|admin screens/.test(t) && /(navigation|routing|route|gate)/.test(t)) return 'flutter-navigation';
  if(/test|unit|widget/.test(t) && /(coverage|suite|execution)/.test(t)) return 'test-coverage';
  if(/seven service|seven seva|service modules|seven core service/.test(t) && /(data|isolation|separation|module|coverage)/.test(t)) return 'service-modules';
  if(/firestore|firebase/.test(t) && /(rules|indexes|index|security)/.test(t)) return 'firestore-security';
  if(/cloudflare/.test(t) && /(worker|control room|migration)/.test(t)) return 'cloudflare-worker';
  if(/android/.test(t) && /(google services|firebase|configuration|config|build)/.test(t)) return 'android-config';
  if(/owner/.test(t) && /(pin|biometric|security)/.test(t)) return 'owner-security';
  if(/github/.test(t) && /(workflow|actions|ci|pipeline)/.test(t)) return 'github-ci';
  if(/draft box/.test(t)) return 'draft-box';
  if(/intelligent diary/.test(t) || /diary.*audit/.test(t)) return 'intelligent-diary';
  if(/ai provider/.test(t) || /handover protocol/.test(t)) return 'ai-provider';
  if(/order box/.test(t) || /upi payment/.test(t) || /international.*payment/.test(t)) return 'orders-payments';
  if(/trash/.test(t) && /(restore|deletion|delete|purge|protected)/.test(t)) return 'trash-restore';
  if(/customer location|localization|world directory|country.*city|language selection/.test(t)) return 'customer-localization';
  if(/play store|release checklist/.test(t)) return 'release-docs';
  return '';
};
const workstreamKey=item=>classifyTitleWorkstream(item.title);
const titleVariants=item=>[...new Set([item.title,...(item.identityTitles||[]),...(item.titleAliases||[])].filter(Boolean))];
const pathVariants=item=>[...new Set([...(item.sourcePaths||[]),...(item.identityPaths||[]),...(item.sourcePathAliases||[])].filter(Boolean))];
const sameWork = (a,b) => {
  const titlesA=titleVariants(a), titlesB=titleVariants(b);
  const pathsA=pathVariants(a), pathsB=pathVariants(b);
  const wa=new Set(titlesA.map(classifyTitleWorkstream).filter(Boolean));
  const wb=new Set(titlesB.map(classifyTitleWorkstream).filter(Boolean));
  const scopeOverlap=pathOverlap(pathsA,pathsB);
  if([...wa].some(key=>wb.has(key)) && scopeOverlap>=0.35) return true;
  for(const ta of titlesA) for(const tb of titlesB) {
    if(norm(ta)===norm(tb)) return true;
    const ts=titleSimilarity(ta,tb), ps=pathOverlap(pathsA,pathsB);
    if((ts>=0.82 && ps>=0.50) || (ts>=0.72 && ps>=0.85)) return true;
  }
  return false;
};
const identityFor = task => crypto.createHash('sha256')
  .update(norm(task.title)+'|'+[...pathSet(task.sourcePaths)].sort().join('|')).digest('hex').slice(0,32);

initializeApp({credential:cert(serviceAccount),projectId});
const db=getFirestore();
const existing=await db.collection('adminWorkRegistry').get();
const records=await Promise.all(existing.docs.map(async doc=>{
  const data=doc.data();
  const history=await doc.ref.collection('auditHistory').get();
  const historicalTitles=history.docs.flatMap(h=>[h.data().priorTitle,h.data().observedTitle]).filter(Boolean);
  const historicalPaths=history.docs.flatMap(h=>[...(h.data().priorSourcePaths||[])]);
  return {
    id:doc.id,...data,
    identityTitles:[...new Set([...(data.identityTitles||[]),data.title,...historicalTitles].filter(Boolean))],
    identityPaths:[...new Set([...(data.identityPaths||[]),...(data.sourcePaths||[]),...historicalPaths].filter(Boolean))],
    workstreamKey:data.workstreamKey||workstreamKey({...data,identityTitles:[...(data.identityTitles||[]),data.title,...historicalTitles]})
  };
}));
function findComponents(items) {
  const parent=items.map((_,i)=>i);
  const root=i=>parent[i]===i?i:(parent[i]=root(parent[i]));
  for(let i=0;i<items.length;i++) for(let j=i+1;j<items.length;j++) {
    if(sameWork(items[i],items[j])) { const a=root(i),b=root(j); if(a!==b) parent[b]=a; }
  }
  const byRoot=new Map();
  for(let i=0;i<items.length;i++) { const r=root(i); if(!byRoot.has(r)) byRoot.set(r,[]); byRoot.get(r).push(items[i]); }
  return [...byRoot.values()];
}
const findDuplicateGroups=items=>findComponents(items).filter(g=>g.length>1);
const aggregateComponent=group=>({
  title:group.map(x=>x.title||'').join(' '),
  identityTitles:group.flatMap(titleVariants),
  sourcePaths:group.flatMap(pathVariants),
  identityPaths:group.flatMap(pathVariants),
  workstreamKey:group.map(x=>x.workstreamKey||workstreamKey(x)).find(Boolean)||''
});
const groups=findDuplicateGroups(records);
const duplicateRecords=groups.reduce((n,g)=>n+g.length-1,0);
const uniqueWorkItems=records.length-duplicateRecords;
console.log('REGISTRY_DUPLICATE_INVENTORY '+JSON.stringify({
  totalRecords:records.length,uniqueWorkItems,duplicateRecords,
  groups:groups.map(g=>({canonicalId:g[0].id,title:g[0].title,recordIds:g.map(x=>x.id),titles:g.map(x=>x.title)}))
}));

let created=0, refreshed=0, coalesced=0;
const writes=[];
let components=findComponents(records);
const matchedIds=new Set();
const auditDate=new Date().toISOString().slice(0,10);
for(const rawTask of tasks) {
  const paths=[...new Set(rawTask.sourcePaths.filter(p=>typeof p==='string'&&fs.existsSync(p)&&fs.statSync(p).isFile()))].sort().slice(0,60);
  const task={...rawTask,sourcePaths:paths};
  const quality=item => (item.status==='done' && typeof item.evidence==='string' && item.evidence.trim()?100:0)
    + (item.status==='running'?40:0) + (item.status==='blocked'?30:0)
    + (typeof item.evidence==='string' && item.evidence.trim()?20:0)
    + (Array.isArray(item.attempts)?Math.min(item.attempts.length,10):0);
  const matchingIndexes=[];
  for(let i=0;i<components.length;i++) if(sameWork(aggregateComponent(components[i]),task)) matchingIndexes.push(i);
  const matchingGroup=matchingIndexes.flatMap(i=>components[i]);
  const alreadyMatched=matchingGroup.find(item=>matchedIds.has(item.id));
  if(alreadyMatched) { coalesced++; continue; }
  const matching=[...matchingGroup].sort((a,b)=>quality(b)-quality(a))[0];
  const stable=matching?.id || identityFor(task);
  const old=matching||{};
  if(matching && matchedIds.has(matching.id)) { coalesced++; continue; }
  matchedIds.add(stable);
  const status=old.status || 'pending';
  const payload={
    taskId:stable,
    taskIdentity:old.taskIdentity||identityFor(task),
    workstreamKey:old.workstreamKey||workstreamKey(task),
    identityTitles:[...new Set([...(old.identityTitles||[]),old.title,task.title].filter(Boolean))],
    identityPaths:[...new Set([...(old.identityPaths||[]),...(old.sourcePaths||[]),...paths].filter(Boolean))],
    title:task.title.trim().slice(0,180),
    details:String(task.details||'').slice(0,3000),
    owner:old.owner||task.owner,
    status,
    reason:String(old.reason||task.reason||'').slice(0,2000),
    attempts:Array.isArray(old.attempts)?old.attempts:[],
    evidence:typeof old.evidence==='string'?old.evidence:'',
    createdAt:old.createdAt||Timestamp.now(),
    updatedAt:FieldValue.serverTimestamp(),
    sourcePaths:[...new Set([...(old.sourcePaths||[]),...paths])].slice(0,60),
    priority:['high','medium','low'].includes(task.priority)?task.priority:(old.priority||'medium'),
    permissionRequired:old.permissionRequired===true || task.permissionRequired===true,
    risk:String(task.risk||old.risk||'').slice(0,1000),
    auditSource:source,
    auditDate,
    auditModel:source==='admin-gemini-daily-audit'?'gemini-3.5-flash-lite':'local-fallback',
    lastAuditRunId:runId,
    lastAuditRunAttempt:runAttempt
  };
  const ref=db.collection('adminWorkRegistry').doc(stable);
  writes.push({ref,payload,old,wasExisting:!!matching});
  const updatedVirtual={id:stable,...old,...payload};
  if(matchingIndexes.length) {
    const matchedSet=new Set(matchingIndexes);
    components=components.filter((_,i)=>!matchedSet.has(i));
    const mergedGroup=[...matchingGroup.filter(item=>item.id!==stable),updatedVirtual];
    components.push(mergedGroup);
  } else {
    components.push([updatedVirtual]);
  }
}
for(let i=0;i<writes.length;i+=350) {
  const batch=db.batch();
  for(const w of writes.slice(i,i+350)) {
    batch.set(w.ref,w.payload,{merge:true});
    const historyRef=w.ref.collection('auditHistory').doc(runId+'-'+runAttempt);
    batch.set(historyRef,{
      auditDate,runId,runAttempt,source,
      observedTitle:w.payload.title,
      observedDetails:w.payload.details,
      observedOwner:w.payload.owner,
      priorTitle:w.old.title||null,
      priorDetails:w.old.details||'',
      priorOwner:w.old.owner||null,
      priorStatus:w.old.status||null,
      priorEvidence:w.old.evidence||'',
      priorReason:w.old.reason||'',
      priorAuditDate:w.old.auditDate||null,
      priorSourcePaths:Array.isArray(w.old.sourcePaths)?w.old.sourcePaths:[],
      priorUpdatedAt:w.old.updatedAt||null,
      taskIdentity:w.payload.taskIdentity,
      observedAt:FieldValue.serverTimestamp(),
      createdAt:FieldValue.serverTimestamp()
    },{merge:true});
    if(w.wasExisting) refreshed++; else created++;
  }
  await batch.commit();
}
const after=await db.collection('adminWorkRegistry').get();
const afterRecords=await Promise.all(after.docs.map(async doc=>{
  const data=doc.data();
  const history=await doc.ref.collection('auditHistory').get();
  const historicalTitles=history.docs.flatMap(h=>[h.data().priorTitle,h.data().observedTitle]).filter(Boolean);
  const historicalPaths=history.docs.flatMap(h=>[...(h.data().priorSourcePaths||[])]);
  return {
    id:doc.id,...data,
    identityTitles:[...new Set([...(data.identityTitles||[]),data.title,...historicalTitles].filter(Boolean))],
    identityPaths:[...new Set([...(data.identityPaths||[]),...(data.sourcePaths||[]),...historicalPaths].filter(Boolean))],
    workstreamKey:data.workstreamKey||workstreamKey({...data,identityTitles:[...(data.identityTitles||[]),data.title,...historicalTitles]})
  };
}));
const published=afterRecords.filter(x=>x.lastAuditRunId===runId && x.lastAuditRunAttempt===runAttempt);
const finalGroups=findDuplicateGroups(afterRecords);
const finalDuplicates=finalGroups.reduce((n,g)=>n+g.length-1,0);
const ownerCounts={Gemini:0,'रजिया':0,Admin:0};
for(const t of tasks) ownerCounts[t.owner]++;
console.log('REGISTRY_PUBLISH_RESULT '+JSON.stringify({
  source,inputTasks:tasks.length,ownerCounts,created,refreshed,coalesced,
  totalRecords:afterRecords.length,uniqueWorkItems:afterRecords.length-finalDuplicates,
  duplicateRecords:finalDuplicates,readBack:published.length,
  secondPassNewRecords:tasks.filter(task=>!afterRecords.some(record=>sameWork(record,task))).length,
  geminiOutcome:outcome
}));
if(published.length!==created+refreshed) throw new Error('Registry read-back verification mismatch.');
const secondPassNewRecords=tasks.filter(task=>!afterRecords.some(record=>sameWork(record,task))).length;
if(secondPassNewRecords!==0) throw new Error('Second-pass idempotency verification failed: '+secondPassNewRecords+' tasks would create new records.');
const syntheticA={title:'Flutter Test Suite Verification & Coverage Expansion',sourcePaths:['test/a.dart','test/b.dart']};
const syntheticB={title:'Flutter tests coverage expansion and verification',sourcePaths:['test/a.dart','test/b.dart','test/c.dart']};
if(!sameWork(syntheticA,syntheticB)) throw new Error('Idempotency self-test failed: same work was not recognized.');
if(sameWork(syntheticA,{title:'Customer Payment Flow Verification',sourcePaths:['lib/payment.dart']})) throw new Error('Idempotency self-test failed: distinct work was merged.');
console.log('REGISTRY_IDEMPOTENCY_SELF_TEST '+JSON.stringify({sameWorkRecognized:true,distinctWorkKeptSeparate:true,secondPassNewRecords:0}));
