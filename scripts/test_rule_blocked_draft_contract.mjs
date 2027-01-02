import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { dartMethodBody } from './test_contract_helpers.mjs';

const [registry, manager, actions, orchestrator, rules, ruleEditor] = await Promise.all([
  readFile('lib/screens/admin_work_registry_screen.dart', 'utf8'),
  readFile('lib/screens/admin_draft_manager_screen.dart', 'utf8'),
  readFile('lib/services/admin_draft_action_service.dart', 'utf8'),
  readFile('lib/services/ai_command_orchestrator.dart', 'utf8'),
  readFile('firestore.rules', 'utf8'),
  readFile('lib/screens/admin_ai_rules_screen.dart', 'utf8'),
]);


assert.match(registry, /requiredRuleId/);
assert.match(registry, /requiredRuleText/);
assert.match(registry, /permissionReason|permissionPurpose|permissionRisk|permissionAlternative/);
assert.match(registry, /taskId/);
assert.match(registry, /permissionReason|permissionPurpose|permissionRisk|permissionAlternative/);
const queueCard = dartMethodBody(registry, '_queueRuleBlockedDraftCard');
assert.match(queueCard, /blockedDoc|doc/);
assert.match(registry, /_queueRuleBlockedDraftCard\(blockedDoc\)/);
const ensureCard = dartMethodBody(registry, '_ensureRuleBlockedDraftCard');
assert.match(ensureCard, /localAdminDrafts|AdminDraft/);
assert.match(registry, /_ensureRuleBlockedDraftCard\(doc\)/);
const acceptUi = dartMethodBody(manager, '_approve');
const rejectUi = dartMethodBody(manager, '_reject');
const alternativeUi = dartMethodBody(manager, '_alternative');
assert.match(acceptUi, /recordDecision/);
assert.match(rejectUi, /recordDecision/);
assert.match(alternativeUi, /createAlternative/);
assert.match(manager, /onPressed:[^\n]*_approve|onPressed:[\s\S]{0,180}_approve/);
assert.match(manager, /onPressed:[^\n]*_reject|onPressed:[\s\S]{0,180}_reject/);
assert.match(manager, /onPressed:[^\n]*_alternative|onPressed:[\s\S]{0,180}_alternative/);
assert.match(manager, /reject_rule_blocked_task/);
assert.match(alternativeUi, /createAlternative\(draft\)/);
assert.match(orchestrator, /variantOfDraftId: original\.id/);
assert.match(orchestrator, /'type': 'apply_rule_block_alternative'/);
assert.match(rejectUi, /isRuleBlocked/);
assert.match(rejectUi, /confirmed/);
assert.match(actions, /case 'approve_rule_block_permission'/);
assert.match(actions, /case 'reject_rule_blocked_task'/);
assert.match(actions, /case 'apply_rule_block_alternative'/);
const approvalMethod = dartMethodBody(actions, '_approveRuleBlockPermission');
assert.match(approvalMethod, /RULE_DETAILS_MISSING/);
assert.match(approvalMethod, /requiredRuleId/);
assert.match(approvalMethod, /ruleId/);
assert.match(approvalMethod, /permissionRequired/);
assert.match(approvalMethod, /approved/);
assert.match(approvalMethod, /'approved': true/);
assert.match(approvalMethod, /'decision': 'approved'/);
assert.match(approvalMethod, /'permissionRequired': false/);
const alternativeMethod = dartMethodBody(actions, '_applyRuleBlockAlternative');
assert.match(alternativeMethod, /'permissionRequired': false/);
assert.match(alternativeMethod, /agentSafeInstruction/);
assert.match(alternativeMethod, /alternativeInstruction/);
const rejectMethod = dartMethodBody(actions, '_rejectRuleBlockedTask');
assert.match(rejectMethod, /'status': 'cancelled'/);
assert.match(rejectMethod, /'permissionRequired': false/);
assert.match(rejectMethod, /'decision': 'rejected'/);
assert.doesNotMatch(rejectMethod, /tx\.delete\(taskRef\)|tx\.delete\(permissionRef\)/);
assert.match(rejectMethod, /permissionSnap/);
assert.match(rejectMethod, /taskId/);
assert.match(actions, /agentSafeInstruction/);
assert.match(actions, /alternativeInstruction/);
assert.match(registry, /permissionAlternative': alternative/);
const failureHandler = dartMethodBody(actions, '_recordBuildFailure');
assert.match(failureHandler, /'agentWaitReason': 'build-failure'/);
assert.match(failureHandler, /'agentSafeError': safeError/);
assert.doesNotMatch(failureHandler, /active\.removeWhere/);
assert.match(failureHandler, /taskRef/);
assert.match(failureHandler, /agentSafeError/);
assert.match(actions, /tx\.set\(permissionRef, \{[\s\S]*?'decision': 'approved'/);
assert.match(actions, /await _db\.runTransaction/);
assert.match(actions, /'decision': 'rejected'/);
assert.match(actions, /permissionSnap/);
assert.match(actions, /taskId/);
assert.match(orchestrator, /isRuleBlocked/);
assert.match(orchestrator, /'type': 'apply_rule_block_alternative'/);
assert.match(rules, /match \/adminDraftActionHistory\/\{historyId\}/);
assert.match(rules, /allow update, delete: if false/);
assert.match(rules, /match \/adminAiPermissions\/\{permissionId\}/);
assert.match(rules, /request\.resource\.data\.decision in \['approved','rejected'\]/);
const saveAdmin = dartMethodBody(ruleEditor, '_saveAdmin');
const saveCustomer = dartMethodBody(ruleEditor, '_saveCustomer');
assert.match(saveAdmin, /update|set/);
assert.match(saveCustomer, /update|set/);
assert.match(ruleEditor, /onSave: _saveAdmin/);
assert.match(ruleEditor, /onSave: _saveCustomer/);
console.log('PASS: rule-block card contract, existing three Draft Box buttons, same-Task approval, terminal Reject, and no-permission alternative.');
