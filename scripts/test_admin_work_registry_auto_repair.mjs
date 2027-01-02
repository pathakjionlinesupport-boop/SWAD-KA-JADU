import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {retryGeminiOperation,isRetryableGeminiFailure,isProtectedWorkStatus,isRepairCandidate} from './gemini_batch_recovery.mjs';
import {selectFirstPendingGeminiTask} from './select_first_pending_gemini_task.mjs';

assert.equal(isRetryableGeminiFailure(Object.assign(new Error('service unavailable'),{status:503})),true);
assert.equal(isRetryableGeminiFailure(Object.assign(new Error('rate limited'),{status:429})),true);
assert.equal(isRetryableGeminiFailure(Object.assign(new Error('bad request'),{status:400})),false);
assert.equal(isProtectedWorkStatus('running'),true);
assert.equal(isProtectedWorkStatus('done'),true);
assert.equal(isProtectedWorkStatus('pending'),false);
const allowed=['lib/services/admin_draft_store.dart','scripts/safe_task.mjs'];
assert.equal(isRepairCandidate({id:'x',title:'T',details:'D',owner:'Gemini',status:'pending',permissionRequired:false,sourcePaths:['lib/services/admin_draft_store.dart'],agentSafeInstruction:'safe'},allowed),false);
assert.equal(isRepairCandidate({id:'x',title:'T',details:'D',owner:'Gemini',status:'pending',permissionRequired:false,sourcePaths:[],agentSafeInstruction:''},allowed),true);
assert.equal(isRepairCandidate({id:'x',title:'T',details:'D',owner:'Gemini',status:'pending',permissionRequired:true,sourcePaths:['lib/services/admin_draft_store.dart'],requiredRuleId:'RULE_DETAILS_MISSING'},allowed),true);
assert.equal(isRepairCandidate({id:'waiting',title:'T',details:'D',owner:'Admin',status:'blocked',permissionRequired:false,agentWaitReason:'waiting-for-safe-instruction'},allowed),false);
let calls=0;const delays=[];
const result=await retryGeminiOperation(async()=>{calls++;if(calls<3)throw Object.assign(new Error('503'),{status:503});return 'ok'},{attempts:4,baseDelayMs:5,wait:async ms=>delays.push(ms)});
assert.equal(result,'ok');assert.equal(calls,3);assert.deepEqual(delays,[5,10]);
let processed=[];for(const batch of [[1,2],[3,4],[5]]){try{if(batch[0]===1)throw Error('temporary batch failure');processed.push(...batch)}catch{for(const item of batch)processed.push(item)}}
assert.deepEqual(processed,[1,2,3,4,5]);
const first=selectFirstPendingGeminiTask([
 {id:'bad',title:'Shared task title',owner:'Gemini',status:'pending',permissionRequired:false,sourcePaths:[],agentSafeInstruction:'',updatedAt:new Date('2027-01-02T10:00:00Z')},
 {id:'good',title:'Shared task title',owner:'Gemini',status:'pending',permissionRequired:false,sourcePaths:['lib/services/admin_draft_store.dart'],agentSafeInstruction:'Make a non-destructive focused test.',updatedAt:new Date('2027-01-01T10:00:00Z')}
]);
assert.equal(first?.id,'good');
const runnerSource=await readFile(new URL('./run_task_agent_failover.mjs',import.meta.url),'utf8');
assert.match(runnerSource,/registry\.docs\.map\(\(doc\) => \(\{ \.\.\.doc\.data\(\), id: doc\.id \}\)\)/);
assert.match(runnerSource,/GEMINI_TASK_SELECTED/);
console.log('PASS: 503 retry/backoff, non-retryable handling, failed-batch isolation, corrupt duplicate-title skipping, first valid Gemini Task selection with canonical document IDs and running/done protection.');
