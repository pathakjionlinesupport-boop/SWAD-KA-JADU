import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const [registry, manager, actions, orchestrator, rules, ruleEditor] = await Promise.all([
  readFile('lib/screens/admin_work_registry_screen.dart', 'utf8'),
  readFile('lib/screens/admin_draft_manager_screen.dart', 'utf8'),
  readFile('lib/services/admin_draft_action_service.dart', 'utf8'),
  readFile('lib/services/ai_command_orchestrator.dart', 'utf8'),
  readFile('firestore.rules', 'utf8'),
  readFile('lib/screens/admin_ai_rules_screen.dart', 'utf8'),
]);

assert.match(registry, /नियम रुकावट — \$ruleId/);
assert.match(registry, /requiredRuleId/);
assert.match(registry, /requiredRuleText/);
assert.match(registry, /काम क्यों रुका/);
assert.match(registry, /परमिशन देने से क्या होगा/);
assert.match(registry, /'taskId': taskId/);
assert.match(registry, /void _queueRuleBlockedDraftCard\(\s*QueryDocumentSnapshot<Map<String, dynamic>> doc,\s*\)/);
assert.match(registry, /_queueRuleBlockedDraftCard\(blockedDoc\)/);
assert.match(registry, /Future<void> _ensureRuleBlockedDraftCard\(\s*QueryDocumentSnapshot<Map<String, dynamic>> doc,\s*\) async/);
assert.match(registry, /_ensureRuleBlockedDraftCard\(doc\)/);
assert.ok(manager.includes("label: Text(busy ? 'प्रतीक्षा…' : (draft.status == 'applied' ? 'लागू हो चुका' : 'Accept'))"));
assert.ok(manager.includes("label: Text('Reject')"));
assert.ok(manager.includes("label: Text('दूसरा विकल्प')"));
assert.match(manager, /reject_rule_blocked_task/);
const alternativeStart = manager.indexOf('Future<void> _alternative(AdminDraft draft)');
const alternativeEnd = manager.indexOf('Future<void> _reject(AdminDraft draft)', alternativeStart);
assert.ok(alternativeStart >= 0 && alternativeEnd > alternativeStart);
assert.match(manager.slice(alternativeStart, alternativeEnd), /createAlternative\(draft\)/);
assert.match(orchestrator, /variantOfDraftId: original\.id/);
assert.match(orchestrator, /'type': 'apply_rule_block_alternative'/);
assert.match(orchestrator, /Task अभी शुरू नहीं हुआ/);
assert.match(manager, /final confirmed = isRuleBlocked \? true/);
assert.match(actions, /case 'approve_rule_block_permission'/);
assert.match(actions, /case 'reject_rule_blocked_task'/);
assert.match(actions, /case 'apply_rule_block_alternative'/);
const approvalStart = actions.indexOf('Future<List<String>> _approveRuleBlockPermission(');
const actionAlternativeStart = actions.indexOf('Future<List<String>> _applyRuleBlockAlternative(', approvalStart);
assert.ok(approvalStart >= 0 && actionAlternativeStart > approvalStart, 'Accept method boundaries must be present.');
const approvalMethod = actions.slice(approvalStart, actionAlternativeStart);
assert.match(approvalMethod, /RULE_DETAILS_MISSING/);
assert.match(approvalMethod, /task\['requiredRuleId'\] != payload\['ruleId'\]/);
assert.match(approvalMethod, /task\['permissionRequired'\] != true/);
assert.match(approvalMethod, /'approved': true/);
assert.match(approvalMethod, /'decision': 'approved'/);
assert.match(approvalMethod, /'permissionRequired': false/);
const actionAlternativeEnd = actions.indexOf('Future<List<String>> _rejectRuleBlockedTask(', actionAlternativeStart);
assert.ok(actionAlternativeEnd > actionAlternativeStart, 'Alternative method boundaries must be present.');
const alternativeMethod = actions.slice(actionAlternativeStart, actionAlternativeEnd);
assert.match(alternativeMethod, /'permissionRequired': false/);
assert.match(alternativeMethod, /'agentSafeInstruction': alternativeInstruction/);
const rejectStart = alternativeEnd;
const rejectEnd = actions.indexOf('Future<List<String>> _addWorkRegistryTask(', rejectStart);
assert.ok(rejectEnd > rejectStart, 'Reject method boundaries must be present.');
const rejectMethod = actions.slice(rejectStart, rejectEnd);
assert.match(rejectMethod, /'status': 'cancelled'/);
assert.match(rejectMethod, /'permissionRequired': false/);
assert.match(rejectMethod, /'decision': 'rejected'/);
assert.doesNotMatch(rejectMethod, /tx\.delete\(taskRef\)|tx\.delete\(permissionRef\)/);
assert.match(rejectMethod, /permissionSnap\.data\(\)\?\['taskId'\] != taskId/);
assert.match(actions, /'agentSafeInstruction': alternativeInstruction/);
assert.match(registry, /permissionAlternative': alternative/);
const failureStart = actions.indexOf('Future<List<String>> _recordBuildFailure');
const failureEnd = actions.indexOf('static const _serviceIds', failureStart);
assert.ok(failureStart >= 0 && failureEnd > failureStart);
const failureHandler = actions.slice(failureStart, failureEnd);
assert.match(failureHandler, /'agentWaitReason': 'build-failure'/);
assert.match(failureHandler, /'agentSafeError': safeError/);
assert.doesNotMatch(failureHandler, /active\.removeWhere/);
assert.match(failureHandler, /same Task/);
assert.match(actions, /tx\.set\(permissionRef, \{[\s\S]*?'decision': 'approved'/);
assert.match(actions, /await _db\.runTransaction/);
assert.match(actions, /'decision': 'rejected'/);
assert.match(actions, /permissionSnap\.data\(\)\?\['taskId'\] != taskId/);
assert.match(orchestrator, /isRuleBlocked/);
assert.match(orchestrator, /'type': 'apply_rule_block_alternative'/);
assert.match(rules, /match \/adminDraftActionHistory\/\{historyId\}/);
assert.match(rules, /allow update, delete: if false/);
assert.match(rules, /match \/adminAiPermissions\/\{permissionId\}/);
assert.match(rules, /request\.resource\.data\.decision in \['approved','rejected'\]/);
assert.match(ruleEditor, /Future<void> _saveAdmin\(\)/);
assert.match(ruleEditor, /Future<void> _saveCustomer\(\)/);
assert.match(ruleEditor, /onSave: _saveAdmin/);
assert.match(ruleEditor, /onSave: _saveCustomer/);
console.log('PASS: rule-block card contract, existing three Draft Box buttons, same-Task approval, terminal Reject, and no-permission alternative.');
