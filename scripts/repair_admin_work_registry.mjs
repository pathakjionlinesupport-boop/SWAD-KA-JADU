import {initializeApp,cert} from 'firebase-admin/app';
import {getFirestore,FieldValue} from 'firebase-admin/firestore';
import {readdirSync,statSync,readFileSync} from 'node:fs';
import {join,relative,sep} from 'node:path';
import {selectFirstPendingGeminiTask} from './select_first_pending_gemini_task.mjs';
import {retryGeminiOperation,isProtectedWorkStatus,isRepairCandidate} from './gemini_batch_recovery.mjs';

const raw=process.env.FIREBASE_SERVICE_ACCOUNT_JSON||'',api=process.env.GEMINI_API_KEY||'',project=process.env.FIREBASE_PROJECT_ID||'swad-ka-jadu';
if(!raw)throw Error('Firebase credential missing; no Registry writes.');
let sa;try{sa=JSON.parse(raw)}catch{sa=JSON.parse(Buffer.from(raw,'base64').toString('utf8'))}
if(sa.project_id!==project)throw Error('Firebase project mismatch.');
initializeApp({credential:cert(sa),projectId:project});const db=getFirestore();
const controlRef=db.doc('adminWorkRegistryControl/current');
const rx=/^(lib\/(services|models|screens|widgets)\/[a-z0-9_]+\.dart|test\/[a-z0-9_]+_test\.dart|scripts\/[a-z0-9_]+\.mjs)$/i,deny=/manual.?setting|admin.?work.?registry|registry|customer|private|credential|secret/i;
function files(dir=process.cwd()){let a=[];for(const n of readdirSync(dir)){if(['.git','node_modules','build','.dart_tool'].includes(n))continue;const p=join(dir,n),r=relative(process.cwd(),p).split(sep).join('/'),s=statSync(p);if(s.isDirectory())a.push(...files(p));else if(rx.test(r)&&(r==='lib/screens/admin_work_registry_screen.dart'||!deny.test(r)))a.push(r)}return a.sort()}
const allowed=files();if(!allowed.length)throw Error('No safe repository paths.');
const manual=readFileSync('assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL.md','utf8').slice(0,9000);
const norm=v=>String(v||'').toLowerCase().replace(/[^a-z0-9\u0900-\u097f]+/g,' ').trim();
const scrub=v=>String(v||'').replace(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi,'[email]').replace(/\+?\d[\d\s().-]{8,}\d/g,'[phone]').replace(/\b(?:AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{16,})\b/g,'[secret]').slice(0,1200);
const perm=['requiredRuleId','requiredRuleText','permissionReason','permissionPurpose','permissionRisk','permissionAlternative'];
const permissionSafeFallback=d=>({
 requiredRuleId:String(d.requiredRuleId||'ADMIN_REVIEW_REQUIRED'),
 requiredRuleText:String(d.requiredRuleText||'Exact rule not grounded; Admin review required; no permission granted.'),
 permissionReason:String(d.permissionReason||'Gemini could not verify the exact rule from the approved manual.'),
 permissionPurpose:String(d.permissionPurpose||'Preserve the task pending explicit Admin review.'),
 permissionRisk:String(d.permissionRisk||'Proceeding without a verified rule could affect protected work.'),
 permissionAlternative:String(d.permissionAlternative||'Keep blocked until Admin confirms the exact scope.')
});
async function callGemini(rows){
 if(!api)throw new Error('Gemini API key missing');
 const prompt=['Return ONLY JSON {"items":[...]} with one item per id. Choose repair, discard, keep_blocked. Discard ONLY obvious junk/non-work with confidence >=0.98; never discard uncertain, running or done work. For repair provide title,details,owner (Gemini/रजिया/Admin),priority,permissionRequired boolean,agentSafeInstruction always,sourcePaths ONLY from allowed list. Never invent paths. If no matching path use keep_blocked. Never invent a permission rule. If permissionRequired true, fill all six permission fields; if exact rule is unknown use ADMIN_REVIEW_REQUIRED and explicitly state Admin review required/no permission granted. Never downgrade security/payment/destructive work to permission=false. Keys: id,action,confidence,discardReason,repairReason,title,details,owner,priority,permissionRequired,agentSafeInstruction,sourcePaths,'+perm.join(',')+'.','ALLOWED PATHS: '+JSON.stringify(allowed),'MANUAL: '+manual,'RECORDS: '+JSON.stringify(rows)].join('\n\n');
 const response=await fetch('https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key='+encodeURIComponent(api),{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({contents:[{role:'user',parts:[{text:prompt}]}],generationConfig:{responseMimeType:'application/json',temperature:0.1}})});
 if(!response.ok){const error=new Error('Gemini HTTP '+response.status);error.status=response.status;throw error}
 const j=await response.json(),txt=j.candidates?.[0]?.content?.parts?.map(p=>p.text||'').join('')||'',o=JSON.parse(txt);
 if(!Array.isArray(o.items)||o.items.length!==rows.length)throw new Error('Incomplete Gemini batch; batch unchanged.');
 return o.items;
}
const snapshot=await db.collection('adminWorkRegistry').get();
const all=snapshot.docs.map(doc=>({ref:doc.ref,id:doc.id,d:doc.data()}));
const ordered=[...all].sort((a,b)=>(b.d.updatedAt?.toMillis?.()||0)-(a.d.updatedAt?.toMillis?.()||0));
const seen=new Map(),duplicates=[];
const duplicateFingerprint=x=>{
 const title=norm(x.d.title),details=norm(x.d.details);
 const paths=Array.isArray(x.d.sourcePaths)?x.d.sourcePaths.map(String).sort().join('|'):'';
 if(!title||!details||!paths)return '';
 return JSON.stringify([title,details,paths,x.d.permissionRequired===true,norm(x.d.agentSafeInstruction)]);
};
for(const item of ordered){
 const fingerprint=duplicateFingerprint(item);if(!fingerprint)continue;
 const explicit=String(item.d.duplicateGroupId||item.d.canonicalWorkId||'').trim();
 const key=(explicit?'g:'+explicit+':':'exact:')+fingerprint;
 if(!seen.has(key)){seen.set(key,item);continue}
 const prior=seen.get(key);
 if(!isProtectedWorkStatus(item.d.status)&&!isProtectedWorkStatus(prior.d.status))duplicates.push(item);
}
const stats={scanned:all.length,repaired:0,discarded:0,duplicatesRemoved:0,blockedForAdmin:0,unresolved:0,retriedRequests:0,failedBatchIds:[],discardReasons:{},repairReasons:{},firstEligibleTask:null};
for(const item of duplicates){
 const explicit=String(item.d.duplicateGroupId||item.d.workGroupId||item.d.canonicalWorkId||'').trim();
 const canonical=seen.get((explicit?'g:'+explicit+':':'exact:')+duplicateFingerprint(item));
 await item.ref.delete();stats.duplicatesRemoved++;
 console.log('REGISTRY_DUPLICATE_REMOVED '+JSON.stringify({id:item.id,canonicalId:canonical?.id||null,reason:'Exact normalized title/details/sourcePaths/permission/instruction fingerprint; canonical record retained.'}));
}
const remaining=all.filter(item=>!duplicates.some(duplicate=>duplicate.id===item.id));
const control=await controlRef.get(),priorProgress=control.data()?.autoRepairProgress||{};
const priorFailed=new Set(Array.isArray(priorProgress.failedIds)?priorProgress.failedIds:[]);
const failed=new Set(),completed=new Set(Array.isArray(priorProgress.completedIds)?priorProgress.completedIds:[]);
const candidates=remaining.filter(item=>priorFailed.has(item.id)||!completed.has(item.id)||isRepairCandidate({...item.d,id:item.id},allowed));
const invalidCandidates=remaining.filter(item=>isRepairCandidate({...item.d,id:item.id},allowed));
const invalidReason=d=>[
 !String(d.title||'').trim()?'missing-title':'',!String(d.details||'').trim()?'missing-details':'',
 !['pending','running','partial','done','blocked','cancelled'].includes(String(d.status||'pending'))?'invalid-status':'',
 !['Gemini','रजिया','Admin'].includes(String(d.owner||'Admin'))?'invalid-owner':'',
 d.owner==='Gemini'&&(!Array.isArray(d.sourcePaths)||!d.sourcePaths.length||d.sourcePaths.some(path=>!allowed.includes(path)))?'unsafe-or-missing-source-paths':'',
 d.permissionRequired===true&&perm.some(key=>typeof d[key]!=='string'||!d[key].trim())?'incomplete-permission-details':'',
 d.owner==='Gemini'&&d.permissionRequired!==true&&['pending','running'].includes(String(d.status||'pending'))&&(!String(d.agentSafeInstruction||'').trim()||String(d.agentSafeInstruction).length>2000)?'missing-safe-instruction':''
].filter(Boolean);
console.log('REGISTRY_INVALID_CANDIDATES '+JSON.stringify(invalidCandidates.map(item=>({id:item.id,reasons:invalidReason(item.d)}))));
const saveProgress=()=>controlRef.set({autoRepairProgress:{completedIds:[...completed].slice(-1000),failedIds:[...failed],lastAttemptAt:FieldValue.serverTimestamp()},updatedAt:FieldValue.serverTimestamp()},{merge:true});
const makeRows=items=>items.map(item=>({id:item.id,title:scrub(item.d.title),details:scrub(item.d.details),reason:scrub(item.d.reason),risk:scrub(item.d.risk),owner:item.d.owner,status:item.d.status,priority:item.d.priority,permissionRequired:item.d.permissionRequired,sourcePaths:item.d.sourcePaths||[],agentSafeInstruction:scrub(item.d.agentSafeInstruction),requiredRuleId:scrub(item.d.requiredRuleId),requiredRuleText:scrub(item.d.requiredRuleText),permissionPurpose:scrub(item.d.permissionPurpose),permissionRisk:scrub(item.d.permissionRisk),permissionAlternative:scrub(item.d.permissionAlternative)}));
async function applyAnswers(items,answers){
 const answerMap=new Map(answers.map(answer=>[String(answer.id),answer]));
 for(const item of items){
  try {
  const answer=answerMap.get(item.id),data=item.d;
  if(!answer||!['repair','discard','keep_blocked'].includes(answer.action))throw new Error('Missing/invalid Gemini action for '+item.id);
  const protectedTask=isProtectedWorkStatus(data.status);
  if(answer.action==='discard'&&!protectedTask&&Number(answer.confidence)>=0.98&&String(answer.discardReason||'').trim()){
   await item.ref.delete();stats.discarded++;
   const reason=String(answer.discardReason).slice(0,180);stats.discardReasons[reason]=(stats.discardReasons[reason]||0)+1;
   failed.delete(item.id);completed.add(item.id);await saveProgress();continue;
  }
  if(answer.action==='keep_blocked'){
   const answerHasVerifiedRule = answer.permissionRequired === true &&
    typeof answer.requiredRuleId === 'string' && answer.requiredRuleId.trim() && answer.requiredRuleId !== 'ADMIN_REVIEW_REQUIRED' &&
    ['requiredRuleText','permissionReason','permissionPurpose','permissionRisk','permissionAlternative'].every(key => typeof answer[key] === 'string' && answer[key].trim());
   const realPermission = data.permissionRequired === true || answerHasVerifiedRule;
   const waitPatch = realPermission
    ? {owner:'Admin',status:protectedTask?data.status:'blocked',permissionRequired:true,...permissionSafeFallback(data),agentWaitReason:'waiting-for-admin'}
    : {owner:'Admin',status:protectedTask?data.status:'blocked',permissionRequired:false,agentWaitReason:'waiting-for-safe-instruction',reason:'Ordinary incomplete work; no permission rule was identified. Waiting for a safe instruction/path, not Admin permission.'};
   await item.ref.set({...waitPatch,updatedAt:FieldValue.serverTimestamp()},{merge:true});
   if(realPermission)stats.blockedForAdmin++;else stats.unresolved++;
   failed.delete(item.id);completed.add(item.id);await saveProgress();continue;
  }
  const patch={
   title:String(answer.title||data.title||'').trim().slice(0,180),
   details:String(answer.details||data.details||'').trim().slice(0,1200),
   owner:['Gemini','रजिया','Admin'].includes(answer.owner)?answer.owner:'Admin',
   priority:['high','medium','low'].includes(answer.priority)?answer.priority:(data.priority||'medium'),
   permissionRequired:data.permissionRequired===true||(answer.permissionRequired===true&&typeof answer.requiredRuleId==='string'&&answer.requiredRuleId.trim()&&answer.requiredRuleId!=='ADMIN_REVIEW_REQUIRED'&&['requiredRuleText','permissionReason','permissionPurpose','permissionRisk','permissionAlternative'].every(key=>typeof answer[key]==='string'&&answer[key].trim())),
   agentSafeInstruction:String(answer.agentSafeInstruction||'').trim().slice(0,1800),
   sourcePaths:Array.isArray(answer.sourcePaths)?[...new Set(answer.sourcePaths.filter(path=>allowed.includes(path)))].slice(0,20):[],
   updatedAt:FieldValue.serverTimestamp()
  };
  if(patch.permissionRequired){
   for(const key of perm)patch[key]=String(answer[key]||'').trim().slice(0,1000);
   if(perm.some(key=>!patch[key]))Object.assign(patch,permissionSafeFallback(data));
  }
  const complete=patch.title&&patch.details&&patch.agentSafeInstruction&&patch.sourcePaths.length&&(!patch.permissionRequired||(perm.every(key=>patch[key])&&patch.requiredRuleId!=='ADMIN_REVIEW_REQUIRED'));
  if(!complete){
   const realPermission = patch.permissionRequired === true;
   Object.assign(patch, realPermission
    ? {owner:'Admin',status:protectedTask?data.status:'blocked',permissionRequired:true,...permissionSafeFallback(data),agentWaitReason:'waiting-for-admin'}
    : {owner:'Admin',status:protectedTask?data.status:'blocked',permissionRequired:false,agentWaitReason:'waiting-for-safe-instruction',reason:'Ordinary incomplete work; waiting for a safe instruction/path, not Admin permission.'});
   if(realPermission)stats.blockedForAdmin++;else stats.unresolved++;
  }else{
   patch.status=protectedTask?data.status:'pending';stats.repaired++;
   const reason=String(answer.repairReason||'Instructions, paths and permissions completed').slice(0,180);
   stats.repairReasons[reason]=(stats.repairReasons[reason]||0)+1;
  }
  await item.ref.set(patch,{merge:true});failed.delete(item.id);completed.add(item.id);await saveProgress();
  }catch(error){
   failed.add(item.id);stats.failedBatchIds.push(item.id);stats.unresolved++;await saveProgress();
   console.log('REGISTRY_RECORD_DEFERRED '+JSON.stringify({id:item.id,error:String(error.message||error),checkpointSaved:true,otherRecordsContinue:true}));
  }
 }
}
async function processBatch(items){
 const rows=makeRows(items);
 let answers;
 try{
  answers=await retryGeminiOperation(()=>callGemini(rows),{
   attempts:4,baseDelayMs:1500,
   onRetry:({attempt,delayMs,error})=>{stats.retriedRequests++;console.log('GEMINI_RETRY '+JSON.stringify({ids:items.map(x=>x.id),attempt,nextDelayMs:delayMs,error:String(error.message||error)}))}
  });
 }catch(error){
  console.log('GEMINI_BATCH_FALLBACK '+JSON.stringify({ids:items.map(x=>x.id),error:String(error.message||error),action:'split-into-single-records'}));
  if(items.length>1){for(const item of items)await processBatch([item]);return}
  failed.add(items[0].id);stats.failedBatchIds.push(items[0].id);stats.unresolved++;
  await saveProgress();
  console.log('GEMINI_BATCH_DEFERRED '+JSON.stringify({id:items[0].id,error:String(error.message||error),checkpointSaved:true,otherBatchesContinue:true}));
  return;
 }
 await applyAnswers(items,answers);
}
const firstBefore=selectFirstPendingGeminiTask(all.map(item=>({...item.d,id:item.id})));
if(firstBefore){stats.firstEligibleTask={id:firstBefore.id,title:String(firstBefore.title||'').slice(0,180)};console.log('ADMIN_WORK_REGISTRY_FIRST_TASK '+JSON.stringify(stats.firstEligibleTask));}
for(let index=0;index<candidates.length;index+=2)await processBatch(candidates.slice(index,index+2));
const after=await db.collection('adminWorkRegistry').get();
const finalRecords=after.docs.map(doc=>({...doc.data(),id:doc.id}));
const firstAfter=selectFirstPendingGeminiTask(finalRecords);
if(firstAfter)stats.firstEligibleTask={id:firstAfter.id,title:String(firstAfter.title||'').slice(0,180)};
const groups=new Set(finalRecords.map(data=>String(data.duplicateGroupId||data.workGroupId||data.canonicalWorkId||norm(data.title)||data.id)));
stats.final={
 total:finalRecords.length,
 invalid:finalRecords.filter(data=>isRepairCandidate(data,allowed)).length,
 duplicateCandidates:finalRecords.length-groups.size,
 pending:finalRecords.filter(data=>data.status==='pending').length,
 running:finalRecords.filter(data=>data.status==='running').length,
 done:finalRecords.filter(data=>data.status==='done').length
};
stats.deferredIds=[...failed];
await controlRef.set({
 lastAutoRepairAt:FieldValue.serverTimestamp(),
 lastAutoRepairStats:stats,
 autoRepairProgress:{completedIds:[...completed].slice(-1000),failedIds:[...failed],lastAttemptAt:FieldValue.serverTimestamp()},
 updatedAt:FieldValue.serverTimestamp()
},{merge:true});
console.log('ADMIN_WORK_REGISTRY_AUTO_REPAIR '+JSON.stringify(stats));
if(process.env.GITHUB_STEP_SUMMARY){
 const fs=await import('node:fs');
 fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,'\n## Master Work List auto-repair (resumable)\n| माप | संख्या |\n|---|---:|\n| जाँचे | '+stats.scanned+' |\n| Gemini सुधार | '+stats.repaired+' |\n| हटाए | '+stats.discarded+' |\n| डुप्लीकेट हटाए | '+stats.duplicatesRemoved+' |\n| Admin review में रोके | '+stats.blockedForAdmin+' |\n| अगले चक्र हेतु सुरक्षित | '+stats.failedBatchIds.length+' |\n| Retry प्रयास | '+stats.retriedRequests+' |\n| अंतिम कुल | '+stats.final.total+' |\n| अंतिम गलत/अधूरे | '+stats.final.invalid+' |\n'+(stats.firstEligibleTask?'पहला पात्र Gemini Task: '+stats.firstEligibleTask.title+' ['+stats.firstEligibleTask.id+']\n':'कोई पात्र Task नहीं मिला।\n'));
}
if(stats.failedBatchIds.length)console.log('PARTIAL_REPAIR: deferred IDs checkpointed; next 15-minute run resumes only those IDs.');
