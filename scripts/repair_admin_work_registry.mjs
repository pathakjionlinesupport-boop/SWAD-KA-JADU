import {initializeApp,cert} from 'firebase-admin/app';
import {getFirestore,FieldValue} from 'firebase-admin/firestore';
import {readdirSync,statSync,readFileSync} from 'node:fs';
import {join,relative,sep} from 'node:path';
import {selectFirstPendingGeminiTask} from './select_first_pending_gemini_task.mjs';
const raw=process.env.FIREBASE_SERVICE_ACCOUNT_JSON||'',api=process.env.GEMINI_API_KEY||'',project=process.env.FIREBASE_PROJECT_ID||'swad-ka-jadu';
if(!raw||!api)throw Error('Firebase/Gemini credentials missing; no writes.');
let sa;try{sa=JSON.parse(raw)}catch{sa=JSON.parse(Buffer.from(raw,'base64').toString('utf8'))}
if(sa.project_id!==project)throw Error('Firebase project mismatch.');
initializeApp({credential:cert(sa),projectId:project});const db=getFirestore();
const rx=/^(lib\/(services|models|screens|widgets)\/[a-z0-9_]+\.dart|test\/[a-z0-9_]+_test\.dart|scripts\/[a-z0-9_]+\.mjs)$/i,deny=/manual.?setting|admin.?work.?registry|registry|customer|private|credential|secret/i;
function files(dir=process.cwd()){let a=[];for(const n of readdirSync(dir)){if(['.git','node_modules','build','.dart_tool'].includes(n))continue;const p=join(dir,n),r=relative(process.cwd(),p).split(sep).join('/'),s=statSync(p);if(s.isDirectory())a.push(...files(p));else if(rx.test(r)&&(r==='lib/screens/admin_work_registry_screen.dart'||!deny.test(r)))a.push(r)}return a.sort()}
const allowed=files();if(!allowed.length)throw Error('No safe repository paths.');
const manual=readFileSync('assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL.md','utf8').slice(0,9000);
const norm=v=>String(v||'').toLowerCase().replace(/[^a-z0-9\u0900-\u097f]+/g,' ').trim();
const scrub=v=>String(v||'').replace(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi,'[email]').replace(/\+?\d[\d\s().-]{8,}\d/g,'[phone]').replace(/\b(?:AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{16,})\b/g,'[secret]').slice(0,1200);
const perm=['requiredRuleId','requiredRuleText','permissionReason','permissionPurpose','permissionRisk','permissionAlternative'];
async function gemini(rows){
 const prompt=['Return ONLY JSON {"items":[...]} with one item per id. For each choose action repair, discard, keep_blocked. Discard ONLY obvious junk/non-work with confidence >=0.98; never discard uncertain, running or done work. For repair provide title,details,owner (Gemini/रजिया/Admin),priority,permissionRequired boolean,agentSafeInstruction always,sourcePaths ONLY from allowed list. Never invent paths. If no matching path use keep_blocked. Never invent a permission rule. If permissionRequired true, fill all six permission fields; if exact rule is unknown use ADMIN_REVIEW_REQUIRED and explicitly state Admin review required/no permission granted. Never downgrade security/payment/destructive work to permission=false. Keys: id,action,confidence,discardReason,repairReason,title,details,owner,priority,permissionRequired,agentSafeInstruction,sourcePaths,'+perm.join(',')+'.','ALLOWED PATHS: '+JSON.stringify(allowed),'MANUAL: '+manual,'RECORDS: '+JSON.stringify(rows)].join('\n\n');
 const r=await fetch('https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key='+encodeURIComponent(api),{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({contents:[{role:'user',parts:[{text:prompt}]}],generationConfig:{responseMimeType:'application/json',temperature:0.1}})});
 if(!r.ok)throw Error('Gemini HTTP '+r.status+'; batch unchanged.');
 const j=await r.json(),txt=j.candidates?.[0]?.content?.parts?.map(p=>p.text||'').join('')||'',o=JSON.parse(txt);
 if(!Array.isArray(o.items)||o.items.length!==rows.length)throw Error('Incomplete Gemini batch; batch unchanged.');
 return o.items;
}
const snap=await db.collection('adminWorkRegistry').get(),all=snap.docs.map(x=>({ref:x.ref,id:x.id,d:x.data()}));
const ordered=[...all].sort((a,b)=>(b.d.updatedAt?.toMillis?.()||0)-(a.d.updatedAt?.toMillis?.()||0)),seen=new Map(),dups=[];
const duplicateFingerprint=x=>{const title=norm(x.d.title),details=norm(x.d.details),paths=Array.isArray(x.d.sourcePaths)?x.d.sourcePaths.map(String).sort().join('|'):'';if(!title||!details||!paths)return '';return JSON.stringify([title,details,paths,x.d.permissionRequired===true,norm(x.d.agentSafeInstruction)])};
for(const x of ordered){const fingerprint=duplicateFingerprint(x);if(!fingerprint)continue;const explicit=String(x.d.duplicateGroupId||x.d.canonicalWorkId||'').trim();const k=(explicit?'g:'+explicit+':':'exact:')+fingerprint;if(!seen.has(k)){seen.set(k,x);continue}const p=seen.get(k);if(!['running','done'].includes(String(x.d.status||'pending'))&&!['running','done'].includes(String(p.d.status||'pending')))dups.push(x)}
const stats={scanned:all.length,repaired:0,discarded:0,duplicatesRemoved:0,blockedForAdmin:0,unresolved:0,discardReasons:{},repairReasons:{},firstGeminiTask:null};
for(const x of dups){await x.ref.delete();stats.duplicatesRemoved++}
const todo=all.filter(x=>!dups.some(y=>y.id===x.id));
for(let i=0;i<todo.length;i+=5){
 const batch=todo.slice(i,i+5),rows=batch.map(x=>({id:x.id,title:scrub(x.d.title),details:scrub(x.d.details),reason:scrub(x.d.reason),risk:scrub(x.d.risk),owner:x.d.owner,status:x.d.status,priority:x.d.priority,permissionRequired:x.d.permissionRequired,sourcePaths:x.d.sourcePaths||[],agentSafeInstruction:scrub(x.d.agentSafeInstruction),requiredRuleId:scrub(x.d.requiredRuleId),requiredRuleText:scrub(x.d.requiredRuleText),permissionPurpose:scrub(x.d.permissionPurpose),permissionRisk:scrub(x.d.permissionRisk),permissionAlternative:scrub(x.d.permissionAlternative)}));
 const answers=await gemini(rows),map=new Map(answers.map(a=>[String(a.id),a]));
 for(const x of batch){const a=map.get(x.id),d=x.d;if(!a||!['repair','discard','keep_blocked'].includes(a.action)){stats.unresolved++;continue}
 const protectedTask=['running','done'].includes(String(d.status||'pending'));
 if(a.action==='discard'&&!protectedTask&&Number(a.confidence)>=0.98&&String(a.discardReason||'').trim()){await x.ref.delete();stats.discarded++;const q=String(a.discardReason).slice(0,180);stats.discardReasons[q]=(stats.discardReasons[q]||0)+1;continue}
 if(a.action==='keep_blocked'){await x.ref.set({owner:'Admin',status:'blocked',permissionRequired:true,requiredRuleId:String(d.requiredRuleId||'ADMIN_REVIEW_REQUIRED'),requiredRuleText:String(d.requiredRuleText||'Admin review required; no permission granted.'),permissionReason:String(d.permissionReason||'Gemini could not safely classify or complete this task.'),permissionPurpose:String(d.permissionPurpose||'Preserve possible real work pending Admin review.'),permissionRisk:String(d.permissionRisk||'Automatic changes could affect protected work.'),permissionAlternative:String(d.permissionAlternative||'Admin review required before execution.'),updatedAt:FieldValue.serverTimestamp()},{merge:true});stats.blockedForAdmin++;stats.unresolved++;continue}
 const patch={title:String(a.title||d.title||'').trim().slice(0,180),details:String(a.details||d.details||'').trim().slice(0,1200),owner:['Gemini','रजिया','Admin'].includes(a.owner)?a.owner:'Admin',priority:['high','medium','low'].includes(a.priority)?a.priority:(d.priority||'medium'),permissionRequired:d.permissionRequired===true||a.permissionRequired===true,agentSafeInstruction:String(a.agentSafeInstruction||'').trim().slice(0,1800),sourcePaths:Array.isArray(a.sourcePaths)?a.sourcePaths.filter(p=>allowed.includes(p)).slice(0,20):[],updatedAt:FieldValue.serverTimestamp()};
 if(patch.permissionRequired){for(const k of perm)patch[k]=String(a[k]||'').trim().slice(0,1000);if(perm.some(k=>!patch[k]))Object.assign(patch,{requiredRuleId:'ADMIN_REVIEW_REQUIRED',requiredRuleText:'Exact rule not grounded in manual; Admin review required; no permission granted.',permissionReason:'Original record lacks grounded rule information.',permissionPurpose:'Preserve task pending Admin review.',permissionRisk:'Proceeding without verified rule could affect protected work.',permissionAlternative:'Keep blocked until Admin confirms scope.'})}
 const complete=patch.title&&patch.details&&patch.agentSafeInstruction&&patch.sourcePaths.length&&(!patch.permissionRequired||(perm.every(k=>patch[k])&&patch.requiredRuleId!=='ADMIN_REVIEW_REQUIRED'));
 if(!complete){Object.assign(patch,{owner:'Admin',status:'blocked',permissionRequired:true,requiredRuleId:'ADMIN_REVIEW_REQUIRED',requiredRuleText:'Admin must confirm exact scope and valid source path.',permissionReason:'Gemini could not safely complete metadata.',permissionPurpose:'Preserve possible real work without authorization.',permissionRisk:'Guessing could affect protected files or services.',permissionAlternative:'Admin supplies exact scope; do not auto-execute.'});stats.blockedForAdmin++;stats.unresolved++}
 else{patch.status=protectedTask?d.status:'pending';stats.repaired++;const q=String(a.repairReason||'Instructions, paths and permissions completed').slice(0,180);stats.repairReasons[q]=(stats.repairReasons[q]||0)+1}
 await x.ref.set(patch,{merge:true});
 }}
const after=await db.collection('adminWorkRegistry').get(),records=after.docs.map(x=>({id:x.id,...x.data()}));
const first=selectFirstPendingGeminiTask(records);
if(first)stats.firstGeminiTask={id:first.id,title:String(first.title||'').slice(0,180),permissionRequired:first.permissionRequired,sourcePaths:first.sourcePaths};
stats.final={total:records.length,invalid:records.filter(d=>!d.title||!d.details||!String(d.agentSafeInstruction||'').trim()||!Array.isArray(d.sourcePaths)||!d.sourcePaths.length||d.sourcePaths.some(p=>!allowed.includes(p))||typeof d.permissionRequired!=='boolean'||(d.permissionRequired&&(!perm.every(k=>String(d[k]||'').trim())||d.requiredRuleId==='ADMIN_REVIEW_REQUIRED'))).length,pending:records.filter(d=>d.status==='pending').length};
await db.doc('adminWorkRegistryControl/current').set({lastAutoRepairAt:FieldValue.serverTimestamp(),lastAutoRepairStats:stats,updatedAt:FieldValue.serverTimestamp()},{merge:true});
console.log('ADMIN_WORK_REGISTRY_AUTO_REPAIR '+JSON.stringify(stats));
if(process.env.GITHUB_STEP_SUMMARY){const fs=await import('node:fs');fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,'\n## Master Work List auto-repair\n| माप | संख्या |\n|---|---:|\n| जाँचे | '+stats.scanned+' |\n| सुधारे | '+stats.repaired+' |\n| हटाए | '+stats.discarded+' |\n| डुप्लीकेट हटाए | '+stats.duplicatesRemoved+' |\n| Admin review में रोके | '+stats.blockedForAdmin+' |\n| अनसुलझे | '+stats.unresolved+' |\n| अंतिम कुल | '+stats.final.total+' |\n| अंतिम गलत/अधूरे | '+stats.final.invalid+' |\n'+(stats.firstGeminiTask?'\nपहला Gemini काम: '+stats.firstGeminiTask.title+' ['+stats.firstGeminiTask.id+']\n':'\nकोई सुरक्षित Gemini-eligible काम नहीं।\n'))}
if(stats.unresolved||stats.final.invalid)process.exitCode=1;
