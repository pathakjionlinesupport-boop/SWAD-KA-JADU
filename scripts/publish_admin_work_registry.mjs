import fs from 'node:fs';
import crypto from 'node:crypto';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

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
  const pathsA=pathVariants(a), pathsB=pathVariants(b);
  const scopeOverlap=pathOverlap(pathsA,pathsB);
  const wa=classifyTitleWorkstream(a.title), wb=classifyTitleWorkstream(b.title);
  if(wa && wb) return wa===wb && scopeOverlap>=0.35;
  if(wa || wb) return false;
  if(norm(a.title)===norm(b.title)) return true;
  const ts=titleSimilarity(a.title,b.title);
  return ts>=0.80 && scopeOverlap>=0.85;
};
const identityFor = task => crypto.createHash('sha256')
  .update(norm(task.title)+'|'+[...pathSet(task.sourcePaths)].sort().join('|')).digest('hex').slice(0,32);


initializeApp({credential:cert(serviceAccount),projectId});
const db=getFirestore();

// Incremental audit: never enumerate the registry and never read auditHistory.
// Each incoming task performs only deterministic-ID and exact-title lookups.
const WORK_CATEGORIES = [
  'Navigation & Screens',
  'Services & Service Modules',
  'Orders & Payments',
  'Firestore & Data',
  'Security & Access',
  'AI & Governance',
  'Admin Workflow & Draft Box',
  'Localization & Global Settings',
  'Notifications & Updates',
  'Backend & Cloudflare',
  'Android & Release',
  'Testing & Quality',
  'Documentation & Compliance',
  'Retention & Recovery',
  'General & Integration'
];
function categoryFor(item) {
  const title=norm(item.title||'');
  const paths=pathVariants(item).join(' ').toLowerCase();
  if(/payment|upi|order|checkout|cart|billing|refund/.test(title)) return 'Orders & Payments';
  if(/trash|restore|retention|purge|deletion|archive/.test(title)) return 'Retention & Recovery';
  if(/authentication|auth|owner|pin|biometric|security|permission|access gate/.test(title)) return 'Security & Access';
  if(/firestore|firebase|database|index|rules|data isolation/.test(title)) return 'Firestore & Data';
  if(/cloudflare|worker|migration|backend|api endpoint/.test(title)) return 'Backend & Cloudflare';
  if(/android|gradle|keystore|apk|aab|release|play store/.test(title)) return 'Android & Release';
  if(/notification|push token|update system/.test(title)) return 'Notifications & Updates';
  if(/localization|language|country|city|currency|world directory|locale/.test(title)) return 'Localization & Global Settings';
  if(/draft box|draft|admin workflow|admin panel|admin work registry|controller|diary/.test(title)) return 'Admin Workflow & Draft Box';
  if(/gemini|ai|governance|model|provider|handover|intelligence/.test(title)) return 'AI & Governance';
  if(/test|coverage|quality|regression|github actions|workflow|ci cd|pipeline/.test(title)) return 'Testing & Quality';
  if(/documentation|privacy policy|data safety|compliance|manual|play listing/.test(title)) return 'Documentation & Compliance';
  if(/seven service|service module|service coverage|service flow|service catalog|catalogue|food editor|dish|menu/.test(title)) return 'Services & Service Modules';
  if(/navigation|routing|route|screen|widget|button|entry point/.test(title)) return 'Navigation & Screens';
  if(/\/test\/|test\\|\.github\/workflows/.test(paths)) return 'Testing & Quality';
  if(/firestore|firebase/.test(paths)) return 'Firestore & Data';
  if(/cloudflare|worker/.test(paths)) return 'Backend & Cloudflare';
  if(/android|gradle/.test(paths)) return 'Android & Release';
  if(/\/docs\/|privacy|data_safety/.test(paths)) return 'Documentation & Compliance';
  if(/\/lib\/services\/|\/lib\/models\//.test(paths)) return 'Services & Service Modules';
  if(/\/lib\/screens\/|\/lib\/widgets\//.test(paths)) return 'Navigation & Screens';
  return 'General & Integration';
}

const normalizedTasks=[];
let coalesced=0;
for(const rawTask of tasks) {
  const paths=[...new Set(rawTask.sourcePaths.filter(p=>typeof p==='string'&&fs.existsSync(p)&&fs.statSync(p).isFile()))].sort().slice(0,60);
  const task={...rawTask,sourcePaths:paths,category:categoryFor({...rawTask,sourcePaths:paths})};
  if(normalizedTasks.some(previous=>sameWork(previous,task))) { coalesced++; continue; }
  normalizedTasks.push(task);
}

const matchedExisting=[];
const newDraftCandidates=[];
const duplicateDraftsSkipped=[];
const rejectedDraftsSkipped=[];
let registryIdentityReads=0;
let exactTitleReads=0;
let draftIdentityReads=0;
let trashIdentityReads=0;
let draftWrites=0;
let quotaStopped=false;
let quotaReason='';

function isQuotaError(error) {
  const code=String(error?.code||'');
  const message=String(error?.message||error||'');
  return code.includes('RESOURCE_EXHAUSTED') || /quota exceeded|resource_exhausted|rate.?limit/i.test(message);
}

for(const task of normalizedTasks) {
  const taskIdentity=identityFor(task);
  const registryRef=db.collection('adminWorkRegistry').doc(taskIdentity);
  const draftRef=db.collection('localAdminDrafts').doc(taskIdentity);
  const trashRef=db.collection('adminTrash').doc('localAdminDrafts__'+taskIdentity);
  try {
    const [identityRecord,titleMatches,draftRecord,rejectedRecord]=await Promise.all([
      registryRef.get(),
      db.collection('adminWorkRegistry').where('title','==',task.title).limit(2).get(),
      draftRef.get(),
      trashRef.get()
    ]);
    registryIdentityReads++;
    exactTitleReads++;
    draftIdentityReads++;
    trashIdentityReads++;

    const existingByTitle=titleMatches.docs.find(doc=>{
      const data=doc.data();
      const overlap=pathOverlap(task.sourcePaths,data.sourcePaths||[]);
      return overlap>=0.35 || (norm(data.title||'')===norm(task.title));
    });
    if(identityRecord.exists || existingByTitle) {
      const match=identityRecord.exists?identityRecord:existingByTitle;
      matchedExisting.push({title:task.title,category:task.category,matchedRecordId:match.id,status:match.data()?.status||'pending'});
      continue;
    }
    if(rejectedRecord.exists) {
      rejectedDraftsSkipped.push({title:task.title,taskIdentity,reason:'Admin rejected earlier; Trash tombstone prevents re-creation'});
      continue;
    }
    if(draftRecord.exists) {
      duplicateDraftsSkipped.push({title:task.title,taskIdentity,reason:'same deterministic Draft identity already exists'});
      continue;
    }

    const draft={
      id:taskIdentity,
      title:String(task.title).slice(0,180),
      details:String(task.details||'').slice(0,3000),
      category:task.category,
      cost:'0',
      costType:'मुफ्त',
      createdAt:new Date().toISOString(),
      status:'pending',
      agentName:'Repository Audit',
      auditIdentity:taskIdentity,
      sourcePaths:task.sourcePaths,
      owner:task.owner,
      reason:String(task.reason||'').slice(0,2000),
      priority:task.priority||'medium',
      permissionRequired:task.permissionRequired===true,
      risk:String(task.risk||'').slice(0,1000),
      actionPayload:{
        type:'add_work_registry_task',
        taskId:taskIdentity,
        auditIdentity:taskIdentity,
        title:String(task.title).slice(0,180),
        details:String(task.details||'').slice(0,3000),
        owner:task.owner,
        reason:String(task.reason||'').slice(0,2000),
        sourcePaths:task.sourcePaths,
        priority:task.priority||'medium',
        permissionRequired:task.permissionRequired===true,
        risk:String(task.risk||'').slice(0,1000),
        auditDate:new Date().toISOString().slice(0,10),
        auditModel:'gemini-3.5-flash-lite'
      }
    };
    try {
      await draftRef.create(draft);
      draftWrites++;
      newDraftCandidates.push({title:draft.title,category:draft.category,taskIdentity,sourcePaths:draft.sourcePaths});
    } catch(error) {
      if(String(error?.code||'').includes('ALREADY_EXISTS')) {
        duplicateDraftsSkipped.push({title:task.title,taskIdentity,reason:'concurrent deterministic create already exists'});
        continue;
      }
      throw error;
    }
  } catch(error) {
    if(isQuotaError(error)) {
      quotaStopped=true;
      quotaReason=String(error?.message||error);
      break; // One stop. No retries or subsequent candidate reads.
    }
    throw error;
  }
}

const result={
  mode:'INCREMENTAL_DRAFT_ONLY',
  source,inputTasks:tasks.length,uniqueInputTasks:normalizedTasks.length,coalescedInputDuplicates:coalesced,
  fixedCategories:WORK_CATEGORIES,
  matchedExisting:matchedExisting.length,
  newDraftCandidates:newDraftCandidates.length,
  duplicateDraftsSkipped:duplicateDraftsSkipped.length,
  rejectedDraftsSkipped:rejectedDraftsSkipped.length,
  registryRecordsCreated:0,
  registryIdentityReads,exactTitleReads,draftIdentityReads,trashIdentityReads,
  draftWrites,
  registryFullCollectionReads:0,
  auditHistoryReads:0,
  quotaStopped,quotaReason,
  geminiOutcome:outcome
};
console.log('REGISTRY_INCREMENTAL_AUDIT_RESULT '+JSON.stringify(result));
console.log('REGISTRY_DRAFT_CANDIDATES '+JSON.stringify(newDraftCandidates));
if(process.env.GITHUB_STEP_SUMMARY) {
  const lines=[
    '## SEVA SANGAM — Incremental Admin Audit',
    '',
    '- **Registry writes:** 0; only Admin-review Drafts may be created.',
    '- **Drafts created:** '+draftWrites,
    '- **Existing work matched:** '+matchedExisting.length,
    '- **Duplicate Drafts skipped:** '+duplicateDraftsSkipped.length,
    '- **Previously rejected Drafts skipped:** '+rejectedDraftsSkipped.length,
    '- **Full Registry reads:** 0',
    '- **auditHistory reads:** 0',
    '- **Per-task identity/title/Draft/Trash lookups:** '+registryIdentityReads+'/'+exactTitleReads+'/'+draftIdentityReads+'/'+trashIdentityReads,
    '- **Quota stop:** '+(quotaStopped?'YES — '+quotaReason:'no quota error'),
    '',
    '### New Drafts sent to the existing Smart Draft Box',
    ...(newDraftCandidates.length?newDraftCandidates.map(x=>'- **'+x.title+'** — '+x.category+'; ID '+x.taskIdentity):['- None']),
    '',
    '### Duplicate Drafts skipped',
    ...(duplicateDraftsSkipped.length?duplicateDraftsSkipped.map(x=>'- '+x.title+' — '+x.reason):['- None']),
    '',
    '### Previously rejected Drafts not recreated',
    ...(rejectedDraftsSkipped.length?rejectedDraftsSkipped.map(x=>'- '+x.title+' — '+x.reason):['- None']),
    '',
    '> Audit never writes to adminWorkRegistry. Only Admin Accept in the app can promote a Draft.'
  ];
  fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,lines.join('\\n')+'\\n');
}
