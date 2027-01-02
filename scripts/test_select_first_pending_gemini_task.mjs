import assert from 'node:assert/strict';
import { makeRulePermissionDraft, selectFirstPendingGeminiTask } from './select_first_pending_gemini_task.mjs';

const base = (id, extra = {}) => ({
  id, owner: 'Gemini', status: 'pending', priority: 'medium', permissionRequired: false,
  agentSafeInstruction: 'Inspect approved source paths, run focused tests, and report evidence without editing protected files.',
  title: 'Task ' + id, createdAt: 1000, updatedAt: 1000,
  sourcePaths: ['scripts/run_task_agent_failover.mjs'], ...extra
});
const first = selectFirstPendingGeminiTask([
  base('low', { priority: 'low', createdAt: 1 }),
  base('high', { priority: 'high', createdAt: 9 }),
  base('admin', { owner: 'Admin', priority: 'high', createdAt: 0 }),
]);
assert.equal(first.id, 'high', 'high-priority Gemini pending item is first, matching Work List ordering');

const sequenced = selectFirstPendingGeminiTask([
  base('seq-2', { sequence: 2, createdAt: 1 }),
  base('seq-1', { sequence: 1, createdAt: 9 }),
]);
assert.equal(sequenced.id, 'seq-1', 'positive sequence is respected');

const duplicate = selectFirstPendingGeminiTask([
  base('canonical', { workGroupId: 'same', updatedAt: 20, createdAt: 10 }),
  base('duplicate', { workGroupId: 'same', updatedAt: 10, createdAt: 1 }),
  base('next', { createdAt: 30 }),
]);
assert.equal(duplicate.id, 'canonical', 'duplicate group is selected only once, newest Work List record wins');

assert.equal(selectFirstPendingGeminiTask([
  base('done', { status: 'done', evidence: 'verified' }),
  base('cancelled', { status: 'cancelled' }),
])?.id, undefined, 'completed and cancelled tasks are not selected');

const permissionTask = base('needs-permission', {
  permissionRequired: true,
  requiredRuleId: 'RULE_27',
  requiredRuleText: 'Admin approval required for this exact operation.',
  permissionPurpose: 'Proceed with same Task.',
  permissionRisk: 'Could change protected state.',
  permissionAlternative: 'Find a no-permission safe route.',
});
const draft = makeRulePermissionDraft(permissionTask.id, permissionTask);
assert.equal(draft.id, 'rule_block_needs-permission');
assert.equal(draft.status, 'pending');
assert.equal(draft.actionPayload.type, 'approve_rule_block_permission');
assert.equal(draft.actionPayload.taskId, permissionTask.id);
assert.equal(draft.actionPayload.ruleId, 'RULE_27');
assert.equal(draft.actionPayload.alternative, 'Find a no-permission safe route.');

const noInstruction = base('no-instruction', { permissionRequired: false, agentSafeInstruction: '' });
assert.equal(selectFirstPendingGeminiTask([noInstruction]), null);
assert.equal(selectFirstPendingGeminiTask([base('waiting-safe', {status:'blocked',agentWaitReason:'waiting-for-safe-instruction'})]), null);
assert.equal(selectFirstPendingGeminiTask([base('waiting-provider', {status:'blocked',agentWaitReason:'waiting-for-provider'})])?.id, 'waiting-provider');
const unsafePath = base('unsafe-path', { permissionRequired: false, agentSafeInstruction: 'Inspect and test the approved existing code safely.', sourcePaths: ['../../secret.json'] });
assert.equal(selectFirstPendingGeminiTask([unsafePath]), null);
const missingRule = base('missing-rule', { permissionRequired: true, requiredRuleId: 'RULE_DETAILS_MISSING', requiredRuleText: '', permissionReason: '', permissionPurpose: '', permissionRisk: '', permissionAlternative: '' });
assert.equal(selectFirstPendingGeminiTask([missingRule]), null);
const completeRule = base('complete-rule', { permissionRequired: true, requiredRuleId: 'RULE_27', requiredRuleText: 'Exact rule text.', permissionReason: 'Reason given.', permissionPurpose: 'Purpose given.', permissionRisk: 'Risk given.', permissionAlternative: 'Alternative given.' });
assert.equal(selectFirstPendingGeminiTask([completeRule])?.id, 'complete-rule');

process.stdout.write('PASS: first pending Gemini task selection, app-equivalent ordering/deduplication, and existing three-way permission Draft payload.\n');
