import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, readFile, rm, readdir } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { createTaskSandbox } from './prepare_gemini_task_sandbox.mjs';
import { assertNoNode20Runtime, assertActionMajorAtLeast } from './test_contract_helpers.mjs';
import { readFile as readSource } from 'node:fs/promises';

const runner = await readSource(new URL('./run_gemini_task_sandbox.mjs', import.meta.url), 'utf8');
const hostRecorder = await readSource(new URL('./record_gemini_sandbox_host_validation.mjs', import.meta.url), 'utf8');
const taskScopeReader = await readSource(new URL('./get_active_task_branch.mjs', import.meta.url), 'utf8');
const buildFinalizer = await readSource(new URL('./finalize_gemini_task_build.mjs', import.meta.url), 'utf8');
const hostFailureRecovery = await readSource(new URL('./record_gemini_host_test_failure.mjs', import.meta.url), 'utf8');
const buildWorkflow = await readSource(new URL('../.github/workflows/build.yml', import.meta.url), 'utf8');
const dailyWorkflow = await readSource(new URL('../.github/workflows/daily-admin-gemini-registry.yml', import.meta.url), 'utf8');
assert.match(runner, /@google\/gemini-cli@latest/);
assert.match(runner, /'--mount', 'type=bind,src=' \+ sandbox \+ ',dst=\/workspace'/);
assert.match(runner, /EVENT_HEAD_BRANCH/);
assert.match(runner, /task\.branch !== taskBranch/);
assert.match(runner, /task\.sandboxPendingBuild === true/);
assert.match(runner, /task\.agentManagerReviewPending !== true/);
assert.match(runner, /WORKER_PROPOSAL\.txt/);
assert.match(runner, /proposalPaths\.some/);
assert.match(runner, /proposalAdditions/);
assert.match(runner, /verifiedProposalFiles/);
assert.match(runner, /originalApprovedContents\.get\(item\.file\)\.includes/);
assert.match(runner, /agentManagerReviewPending: false/);
assert.match(taskScopeReader, /agentManagerReviewPending !== true/);
assert.match(taskScopeReader, /proposalPaths\.some/);
assert.match(taskScopeReader, /git', \['ls-remote'/);
assert.match(buildFinalizer, /task\.sandboxPendingBuild !== true/);
assert.match(buildFinalizer, /task\.agentManagerReviewPending !== false/);
assert.match(buildFinalizer, /'full APK Build #'/);
assert.match(hostFailureRecovery, /agentWaitReason: 'build-failure'/);
assert.match(hostFailureRecovery, /agentSafeError: evidence/);
assert.match(hostFailureRecovery, /active\.Gemini !== taskId/);
assert.match(runner, /status: 'blocked'/);
assert.ok(runner.includes("collection('checkpoints')"));
assert.ok(hostRecorder.includes('sandboxPendingBuild !== true'));
assert.ok(hostRecorder.includes('flutter analyze --no-pub'));
assert.ok(hostRecorder.includes('flutter test --no-pub'));
assert.match(hostRecorder, /approved\.includes\(file\)/);
assert.match(runner, /GEMINI_API_KEY=' \+ proxyMarker/);
assert.match(runner, /proxyMarker = 'local-sandbox-proxy-marker'/);
assert.doesNotMatch(runner, /randomBytes/);
assert.match(runner, /x-goog-api-key': apiKey/);
assert.match(runner, /'--network', 'host'/);
assert.match(runner, /createServer/);
assert.match(runner, /'--read-only'/);
assert.doesNotMatch(runner, /'--env', 'FIREBASE_SERVICE_ACCOUNT_JSON=/);
assert.doesNotMatch(runner, /'--env', 'GEMINI_API_KEY=' \+ apiKey/);
assert.match(runner, /git push origin main && git merge main/);
assert.match(runner, /run_shell_command/);
assert.match(runner, /copyFile\(path\.join\(sandbox, relative\), destination\)/);
assert.match(runner, /GEMINI_SANDBOX_WRITE_PROOF/);
assert.match(runner, /GEMINI_SANDBOX_REPLACE_PROOF/);

const root = await mkdtemp(path.join(os.tmpdir(), 'task-source-'));
const target = await mkdtemp(path.join(os.tmpdir(), 'task-sandbox-'));
try {
  await mkdir(path.join(root, 'lib/services'), { recursive: true });
  await mkdir(path.join(root, 'lib/screens'), { recursive: true });
  await mkdir(path.join(root, 'lib/widgets'), { recursive: true });
  await writeFile(path.join(root, 'lib/services/safe_service.dart'), 'class SafeService {}');
  await writeFile(path.join(root, 'lib/screens/safe_screen.dart'), 'class SafeScreen {}');
  await writeFile(path.join(root, 'lib/screens/admin_work_registry_screen.dart'), 'class AdminWorkRegistryScreen {}');
  await writeFile(path.join(root, 'lib/widgets/safe_widget.dart'), 'class SafeWidget {}');
  await writeFile(path.join(root, 'lib/screens/admin_manual_settings_screen.dart'), 'PRIVATE ADMIN SETTINGS');
  const result = await createTaskSandbox({
    approvedPaths: ['lib/services/safe_service.dart', 'lib/screens/safe_screen.dart', 'lib/screens/admin_work_registry_screen.dart', 'lib/widgets/safe_widget.dart'],
    sourceRoot: root, target: path.join(target, 'isolated'),
  });
  assert.equal(result.manifest.length, 4);
  assert.equal(await readFile(path.join(result.sandbox, 'lib/services/safe_service.dart'), 'utf8'), 'class SafeService {}');
  assert.equal(await readFile(path.join(result.sandbox, 'lib/screens/safe_screen.dart'), 'utf8'), 'class SafeScreen {}');
  assert.equal(await readFile(path.join(result.sandbox, 'lib/screens/admin_work_registry_screen.dart'), 'utf8'), 'class AdminWorkRegistryScreen {}');
  assert.equal(await readFile(path.join(result.sandbox, 'lib/widgets/safe_widget.dart'), 'utf8'), 'class SafeWidget {}');
  await assert.rejects(readFile(path.join(result.sandbox, 'lib/screens/admin_manual_settings_screen.dart')));
  const settings = JSON.parse(await readFile(path.join(result.sandbox, '.gemini/settings.json'), 'utf8'));
  assert.equal(settings.tools.sandbox, false);
  assert.deepEqual(settings.tools.sandboxAllowedPaths, []);
  assert.equal(settings.tools.sandboxNetworkAccess, false);
  assert.deepEqual(settings.tools.core, ['read_file', 'replace', 'write_file']);
  assert(!settings.tools.core.some((tool) => tool.startsWith('run_shell_command')));
  assert.equal(settings.general.defaultApprovalMode, 'auto_edit');
  assert.equal(settings.tools.core.includes('run_shell_command'), false);
  assert(!settings.tools.core.some((tool) => tool.includes('git')));
  for (const bad of [
    '../secrets.json', '.env', 'lib/screens/admin_manual_settings_screen.dart',
    'lib/services/admin_work_registry_service.dart', 'lib/services/customer_service.dart',
  ]) {
    await assert.rejects(createTaskSandbox({ approvedPaths: [bad], sourceRoot: root, target: path.join(target, 'reject-' + Math.random().toString(16).slice(2)) }));
  }
  await assert.rejects(createTaskSandbox({ approvedPaths: ['lib/services/safe_service.dart', 'lib/services/safe_service.dart'], sourceRoot: root, target: path.join(target, 'duplicate') }));
  await assert.rejects(createTaskSandbox({ approvedPaths: ['lib/services/safe_service.dart'], sourceRoot: root, target: path.join(root, 'inside') }));
  console.log('Task sandbox isolation contract tests passed (approved path copy, private path exclusion, outer Docker isolation, no shell/Git tools).');
} finally {
  await rm(root, { recursive: true, force: true });
  await rm(target, { recursive: true, force: true });
}

assert.match(buildWorkflow, /needs: sandbox-gemini-task/);
assert.match(buildWorkflow, /cancel-in-progress: false/);
const workflowNames = await readdir(new URL('../.github/workflows/', import.meta.url));
const workflowSources = await Promise.all(workflowNames.filter(name => /\\.ya?ml$/i.test(name)).map(name => readSource(new URL('../.github/workflows/' + name, import.meta.url))));
const allWorkflowText = workflowSources.join('\\n');
assertNoNode20Runtime(allWorkflowText);
assertActionMajorAtLeast(allWorkflowText, 'actions/checkout', 5);
assertActionMajorAtLeast(allWorkflowText, 'actions/setup-node', 6);
assertActionMajorAtLeast(allWorkflowText, 'actions/cache', 5);
assertActionMajorAtLeast(allWorkflowText, 'actions/upload-artifact', 7);
assertActionMajorAtLeast(buildWorkflow, 'actions/download-artifact', 8);
assertActionMajorAtLeast(buildWorkflow, 'actions/setup-python', 6);
assertActionMajorAtLeast(buildWorkflow, 'softprops/action-gh-release', 3);
assert.match(buildWorkflow, /build_reason:/);
assert.match(buildWorkflow, /full_task_ready/);
assert.match(buildWorkflow, /full_repair_ready/);
assert.match(buildWorkflow, /admin_explicit_order/);
assert.ok(buildWorkflow.includes('TASK_BRANCH: ${{ github.head_ref || github.ref_name }}'));
assert.ok(buildWorkflow.includes('EVENT_HEAD_BRANCH: ${{ github.head_ref || github.ref_name }}'));
assert.ok(buildWorkflow.includes('TASK_BRANCH="${{ github.head_ref || github.ref_name }}"'));
assert.doesNotMatch(buildWorkflow, /TASK_BRANCH: \\$\\{\\{ github\\.head_ref \\}\\}/);
assert.doesNotMatch(buildWorkflow, /EVENT_HEAD_BRANCH: \\$\\{\\{ github\\.head_ref \\}\\}/);
assert.doesNotMatch(buildWorkflow, /git commit -m "Apply Host-validated Gemini Task sandbox changes"/);
assert.doesNotMatch(buildWorkflow, /git push origin "\$TASK_BRANCH"/);
assert.match(dailyWorkflow, /cron: '\*\/15 \* \* \* \*'/);
assert.match(dailyWorkflow, /cron: '30 4 \* \* \*'/);
assert.match(dailyWorkflow, /uses:\s*actions\/upload-artifact@v\d+/);
assert.match(dailyWorkflow, /gh workflow run build\.yml/);
assert.doesNotMatch(dailyWorkflow, /git commit -m "Apply isolated Gemini Manager review after Host tests"/);
assert.doesNotMatch(dailyWorkflow, /git push origin "HEAD:refs\/heads\/\$TASK_BRANCH"/);
assert.match(buildWorkflow, /audit_duplicate_ui\.mjs/);
