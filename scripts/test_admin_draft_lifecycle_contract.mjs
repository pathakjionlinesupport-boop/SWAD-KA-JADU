import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const read = path => readFile(path, 'utf8');
const [workflow, monitor, store, chat, manager, orchestrator, cleaner, repair, recovery] = await Promise.all([
  read('.github/workflows/daily-admin-gemini-registry.yml'),
  read('scripts/report_admin_work_registry_status.mjs'),
  read('lib/services/admin_draft_store.dart'),
  read('lib/screens/admin_gemini_chat_screen.dart'),
  read('lib/screens/admin_draft_manager_screen.dart'),
  read('lib/services/ai_command_orchestrator.dart'),
  read('scripts/cleanup_obsolete_build_drafts.mjs'),
  read('scripts/repair_admin_work_registry.mjs'),
  read('scripts/gemini_batch_recovery.mjs'),
]);
const runner = workflow.slice(workflow.indexOf('  registry-agent-runner:'), workflow.indexOf('  sandbox-gemini-task:'));
const agentRunner = await read('scripts/run_task_agent_failover.mjs');
const buildWorkflow = await read('.github/workflows/build.yml');
assert.match(runner, /actions\/checkout@v5/);
assert.equal((runner.match(/^    steps:/gm) || []).length, 1, 'Registry Agent Runner must have exactly one steps block.');
assert.match(runner, /node scripts\/run_task_agent_failover\.mjs/);
assert.match(monitor, /ADMIN_WORK_REGISTRY_INTEGRITY/);
assert.match(monitor, /totalRecords/);
assert.match(monitor, /duplicateRecordCandidates/);
assert.match(monitor, /invalidRecords/);
assert.ok(monitor.indexOf('ADMIN_WORK_REGISTRY_INTEGRITY') < monitor.indexOf("const lock = await db.doc('adminWorkRegistryControl/current').get()"));
assert.match(runner, /Install Agent Runner Firebase dependency[\s\S]*npm install --no-save --package-lock=false firebase-admin/);
assert.match(cleaner, /payload\.type\s*===\s*'record_build_failure'/);
assert.match(cleaner, /Authorization:\s*'Bearer '\s*\+\s*token/);
assert.match(cleaner, /failedBuild < latestBuild/);
assert.match(cleaner, /collection\('localAdminDrafts'\)\.get\(\)/);
assert.match(cleaner, /targetDrafts2127And2129/);
assert.match(workflow, /GH_TOKEN:\s*\$\{\{ github\.token \}\}/);
assert.match(workflow, /cron: '\*\/15 \* \* \* \*'/);
assert.match(workflow, /cron: '30 4 \* \* \*'/, 'Daily audit remains scheduled for 10:00 AM IST.');
assert.match(workflow, /node-version: '24\.12\.0'/);
const autoRepair = workflow.slice(workflow.indexOf('  registry-auto-repair:'), workflow.indexOf('  registry-agent-runner:'));
assert.match(autoRepair, /if: always\(\)/);
assert.match(repair, /failedIds/);
assert.match(repair, /checkpointSaved:true/);
assert.match(repair, /for\(let index=0;index<candidates\.length;index\+=2\)/);
assert.match(recovery, /attempts = 4/);
assert.match(recovery, /baseDelayMs \* \(2 \*\* \(attempt - 1\)\)/);
assert.match(cleaner, /failedBuild < latestBuild/);
assert.match(workflow, /cleanup_obsolete_build_drafts\.mjs/);
assert.match(store, /Future<void> remove\(String id, \{String status = 'rejected'\}\)/);
const loadStart = store.indexOf('Future<List<AdminDraft>> load()');
const loadEnd = store.indexOf('Future<void> save(', loadStart);
assert.ok(loadStart >= 0 && loadEnd > loadStart);
const loadMethod = store.slice(loadStart, loadEnd);
assert.match(loadMethod, /if \(_canUseCloud\)[\s\S]*?collection\('localAdminDrafts'\)\.get\(\)/);
assert.doesNotMatch(loadMethod, /if \(raw == null \|\| raw\.isEmpty\) return \[\];/);
assert.match(chat, /_historyArchivePrefix/);
assert.match(chat, /_messages\.clear\(\)/);
assert.match(chat, /_scheduleDailyClear\(\)/);
assert.match(chat, /DateTime\(now\.year, now\.month, now\.day \+ 1\)/);
assert.match(chat, /_dailyResetTimer\?\.cancel\(\)/);
assert.match(chat, /_storage\.delete\(key: _historyKey\)/);
assert.match(manager, /await AdminDraftStore\.instance\.remove\(draft\.id\)/);
const rejectUiStart = manager.indexOf('Future<void> _reject(AdminDraft draft)');
const rejectUiEnd = manager.indexOf('Future<void> _approveGovernmentDraft', rejectUiStart);
assert.ok(rejectUiStart >= 0 && rejectUiEnd > rejectUiStart, 'Reject UI method boundaries must be present.');
const rejectUiMethod = manager.slice(rejectUiStart, rejectUiEnd);
assert.match(rejectUiMethod, /await AdminDraftStore\.instance\.remove\(draft\.id\)/);
assert.match(rejectUiMethod, /recordDecision\(draft: draft, action: 'reject'/);
assert.ok(rejectUiMethod.indexOf('remove(draft.id)') < rejectUiMethod.indexOf("action: 'reject'"), 'Reject must remove the Draft before recording its History decision.');
assert.match(rejectUiMethod, /Draft rejected: सूची से हटाया, काम बंद और रिकॉर्ड History में सुरक्षित/);
assert.doesNotMatch(manager, /archiveLocalDraft\(draft\)/);
assert.match(manager, /createAlternative\(draft\)/);
assert.match(orchestrator, /variantOfDraftId: original\.id/);
assert.match(orchestrator, /type': 'apply_rule_block_alternative'/);
assert.match(orchestrator, /Task अभी शुरू नहीं हुआ/);
assert.match(orchestrator, /Gemini post-check/);
assert.match(orchestrator, /Action service ने लागू करके read-back दिया/);
assert.match(manager, /allow-listed action\/read-back \u2192 Gemini explanation/);
const actionService = await read('lib/services/admin_draft_action_service.dart');
const rules = await read('firestore.rules');
const approveStart = actionService.indexOf('Future<List<String>> _approveRuleBlockPermission(');
const alternativeStart = actionService.indexOf('Future<List<String>> _applyRuleBlockAlternative(', approveStart);
assert.ok(approveStart >= 0 && alternativeStart > approveStart, 'Accept method boundaries must be present.');
const approvalMethod = actionService.slice(approveStart, alternativeStart);
assert.match(approvalMethod, /'status': canStartNow \? 'running' : 'pending',[\s\S]*?'permissionRequired': false,[\s\S]*?'branch': taskBranch/);
const rejectStart = actionService.indexOf('Future<List<String>> _rejectRuleBlockedTask(');
const rejectEnd = actionService.indexOf('Future<List<String>> _addWorkRegistryTask(', rejectStart);
assert.ok(rejectStart >= 0 && rejectEnd > rejectStart, 'Reject method boundaries must be present.');
const rejectMethod = actionService.slice(rejectStart, rejectEnd);
assert.match(rejectMethod, /'status': 'cancelled'/);
assert.match(rejectMethod, /'permissionRequired': false/);
assert.match(rejectMethod, /'decision': 'rejected'/);
assert.doesNotMatch(rejectMethod, /tx\.delete\(taskRef\)|tx\.delete\(permissionRef\)|checkpoints\.docs/);
assert.match(store, /status.*rejected/);
assert.match(manager, /action: 'accept'/);
assert.match(manager, /status: 'applied'/);
assert.match(manager, /status: 'second_option'/);
assert.match(store, /adminDraftActionHistory/);
assert.doesNotMatch(actionService, /needsSandboxScope/);
assert.match(runner, /TASK_BRANCH_READY/);
assert.ok(runner.includes('refs/heads/main'));
assert.match(rules, /match \/adminDraftActionHistory/);
assert.match(rules, /allow update, delete: if false/);
assert.match(store, /recentDecisionHistory/);
assert.match(workflow, /contents: write/);
assert.ok(workflow.includes('actions/checkout@v5'));
assert.ok(workflow.includes('actions/setup-node@v6'));
assert.ok(workflow.includes('actions/cache@v5'));
assert.match(buildWorkflow, /TOTAL=\{total\} PASS=\{len\(passed\)\} FAIL=\{len\(failures\)\} SKIP=\{len\(skipped\)\} PASS_PERCENT=/);
assert.match(buildWorkflow, /percentage < 95\.0/);
assert.match(buildWorkflow, /PREBUILD_AUDIT_PHASE: final/);
assert.match(buildWorkflow, /name: Aggregate all pre-build validation results[\s\S]*?if: always\(\)/);
assert.match(buildWorkflow, /name: Build Signed Release APK[\s\S]*?run: flutter build apk/);
console.log('PASS: Registry runner checkout, integrity counts, obsolete Build Draft cleanup, clean Chat session, and three-button Draft lifecycle contracts.');
