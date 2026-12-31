'use strict';
const admin=require('firebase-admin');
const crypto=require('crypto');
const {URL}=require('node:url');
const {crawl,batches}=require('./source-crawler');
const {extractBatch,present,specificDocuments}=require('./extractor');
if(!process.env.FIREBASE_SERVICE_ACCOUNT)throw Error('FIREBASE_SERVICE_ACCOUNT_SWAD_KA_JADU repository secret is missing');
let serviceAccount;
try{serviceAccount=JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT);}catch(e){throw Error('FIREBASE_SERVICE_ACCOUNT_SWAD_KA_JADU is not valid JSON: '+e.message);}
admin.initializeApp({credential:admin.credential.cert(serviceAccount),projectId:'swad-ka-jadu'});
const db=admin.firestore();
const MODE=process.env.WORKER_MODE||'sample-one';

function valid(x,now=new Date()){
 if(!present(x.name)||!present(x.sourceUrl)||!specificDocuments(x.documents)||!present(x.applyUrl))return false;
 if(x.type==='scheme')return present(x.benefit)&&present(x.eligibility)&&present(x.howToApply);
 if(x.type==='job')return present(x.nameHindi)&&present(x.department)&&present(x.posts)&&present(x.education)&&present(x.age)&&present(x.fee)&&present(x.formStart)&&Date.parse(x.deadline)>now.getTime()&&present(x.notificationUrl);
 return false;
}
async function removeIncompleteDrafts(){
 const snap=await db.collection('governmentSchemeDrafts').get();let removed=0;
 for(const d of snap.docs)if(!valid(d.data())){await d.ref.delete();removed++;}
 console.log('INCOMPLETE_DRAFTS_REMOVED '+removed);
}
async function refreshCompletedRequests(){
 const snap=await db.collection('governmentSchemeRequests').where('status','==','completed').limit(20).get();
 for(const d of snap.docs)await d.ref.update({status:'queued',refreshRequestedAt:admin.firestore.FieldValue.serverTimestamp()});
 console.log('OLD_COMPLETED_REQUESTS_REQUEUED '+snap.size);
}
async function queuedRequests(){
 const snap=await db.collection('governmentSchemeRequests').where('status','in',['queued','processing','sampled','sample_failed']).limit(10).get();
 if(!snap.empty)return snap.docs;
 if(MODE==='full')return [];
 const ref=await db.collection('governmentSchemeRequests').add({status:'queued',requestedBy:'government-worker-refresh',createdAt:admin.firestore.FieldValue.serverTimestamp(),scope:['central','punjab'],domains:['pib.gov.in','india.gov.in','upsc.gov.in','ibps.in']});
 return [await ref.get()];
}
async function saveItem(item,requestId,now){
 if(!valid(item,now))return false;
 const id=crypto.createHash('sha256').update(item.sourceUrl+'|'+item.name).digest('hex');
 const expiry=item.deadline?new Date(new Date(item.deadline).getTime()+7*86400000):new Date('2099-12-31T00:00:00Z');
 await db.collection('governmentSchemeDrafts').doc(id).set({...item,status:'pending',createdAt:admin.firestore.FieldValue.serverTimestamp(),sourceDomain:new URL(item.sourceUrl).hostname,requestId,deleteAfter:admin.firestore.Timestamp.fromDate(expiry)},{merge:true});
 console.log('VERIFIED_DRAFT_SAVED '+JSON.stringify({id,type:item.type,name:item.name,nameHindi:item.nameHindi||'',posts:item.posts||'',deadlineTime:item.deadlineTime||'',education:item.education||'',age:item.age||'',fee:item.fee||'',formStart:item.formStart||'',deadline:item.deadline,documents:item.documents,applyUrl:item.applyUrl,sourceUrl:item.sourceUrl,notificationUrl:item.notificationUrl||''}));
 return true;
}
async function main(){
 if(!process.env.GEMINI_API_KEY)throw Error('GEMINI_API_KEY repository secret is missing');
 await removeIncompleteDrafts();
 if(MODE==='sample-one'||process.env.REFRESH_COMPLETED_REQUESTS==='true')await refreshCompletedRequests();
 const requests=await queuedRequests();
 if(!requests.length){console.log('NO_QUEUED_REQUESTS');return;}
 const now=new Date(),{pages,counts}=await crawl({sample:MODE==='sample-one'}),allBatches=batches(pages);
 let schemeCount=0,jobCount=0,sampleSaved=false;const errors=[];
 console.log('WORKER_MODE '+MODE+' | QUEUED_REQUESTS '+requests.length+' | NOTIFICATION_BATCHES '+allBatches.length);
 const requestId=requests[0].id;
 for(const batch of allBatches){
  console.log('PROCESS_BATCH '+batch.domain+' pages='+batch.pages.length+' pdfs='+batch.pages.filter(p=>p.isNotificationPdf).length);
  if(MODE==='sample-one'&&(!['upsc.gov.in','ibps.in'].includes(batch.domain)||sampleSaved))continue;
  try{
   const out=await extractBatch(batch,now);
   for(const item of [...out.schemes,...out.jobs]){
    if(MODE==='sample-one'&&(item.type!=='job'||sampleSaved))continue;
    if(await saveItem(item,requestId,now)){
     if(item.type==='scheme')schemeCount++;else jobCount++;
     if(MODE==='sample-one'){sampleSaved=true;break;}
    }
   }
  }catch(e){errors.push({domain:batch.domain,error:String(e.message||e)});console.error('GEMINI_BATCH_ERROR '+batch.domain+' '+String(e.message||e));}
  if(MODE==='sample-one'&&sampleSaved)break;
 }
 if(MODE==='sample-one'){
  await requests[0].ref.update({status:sampleSaved?'sampled':'sample_failed',sampleJobDraftCount:jobCount,sourceErrors:errors,sourcePageCounts:counts.map(c=>({website:c.website||'',status:c.status||'not available',textCharacters:Number(c.textCharacters)||0,accepted:!!c.accepted,error:c.error||null,documentType:c.documentType||null})),completedAt:admin.firestore.FieldValue.serverTimestamp()});
  console.log('SAMPLE_ONE_RESULT '+JSON.stringify({saved:sampleSaved,jobs:jobCount,schemes:schemeCount,requestId}));
  if(!sampleSaved)throw Error('No fully verified sample job was found; no incomplete draft was saved.');
  return;
 }
 for(let i=0;i<requests.length;i++){
  const d=requests[i];
  await d.ref.update({
   status:'completed',
   draftCount:i===0?schemeCount+jobCount:0,
   schemeDraftCount:i===0?schemeCount:0,
   jobDraftCount:i===0?jobCount:0,
   ...(i===0?{sourceErrors:errors,sourcePageCounts:counts.map(c=>({website:c.website||'',status:c.status||'not available',textCharacters:Number(c.textCharacters)||0,accepted:!!c.accepted,error:c.error||null,documentType:c.documentType||null}))}:{supersededBy:requestId}),
   completedAt:admin.firestore.FieldValue.serverTimestamp()
  });
 }
 console.log('ALL_QUEUED_REQUESTS_COMPLETE '+JSON.stringify({requests:requests.length,schemes:schemeCount,jobs:jobCount,total:schemeCount+jobCount,errors:errors.length}));
}
main().catch(e=>{console.error(e);process.exit(1);});
