import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { runAgentFailover, PROVIDER_ORDER, packetizeSafeParts } from './agent_provider_runtime.mjs';
import { selectFirstPendingGeminiTask, makeRulePermissionDraft } from './select_first_pending_gemini_task.mjs';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!raw) throw new Error('Firebase Admin credential missing; Agent execution stopped.');
let account;
try { account = JSON.parse(raw); } catch { account = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch.');
initializeApp({ credential: cert(account), projectId });
const db = getFirestore();

const controlRef = db.doc('adminWorkRegistryControl/current');
let lockSnap = await controlRef.get();
let activeMap = lockSnap.data()?.activeTaskIds;
let activeIds = activeMap && typeof activeMap === 'object' ? Object.values(activeMap) : [];
const legacyActiveId = String(lockSnap.data()?.activeTaskId || '');
if (activeIds.length === 0 && !legacyActiveId) {
  const selection = await db.runTransaction(async (tx) => {
    const control = await tx.get(controlRef);
    const controlData = control.data() || {};
    const currentMap = controlData.activeTaskIds;
    const currentIds = currentMap && typeof currentMap === 'object' ? Object.values(currentMap) : [];
    const currentLegacy = String(controlData.activeTaskId || '');
    if (currentIds.length !== 0 || currentLegacy) return { status: 'busy' };

    // Use the same ordering and deduplication key as the existing Admin Work List.
    const registry = await tx.get(db.collection('adminWorkRegistry'));
    const records = registry.docs.map((doc) => ({ ...doc.data(), id: doc.id }));
    const first = selectFirstPendingGeminiTask(records);
    if (!first) return { status: 'no-pending-gemini-task' };

    const taskRef = db.collection('adminWorkRegistry').doc(first.id);
    if (first.permissionRequired === true) {
      const draftRef = db.collection('localAdminDrafts').doc('rule_block_' + first.id);
      const draftSnap = await tx.get(draftRef);
      if (!draftSnap.exists) tx.create(draftRef, makeRulePermissionDraft(first.id, first));
      return { status: 'waiting-for-admin-permission', taskId: first.id, draftCreated: !draftSnap.exists };
    }

    tx.set(controlRef, {
      activeTaskIds: { Gemini: first.id },
      activeTaskId: FieldValue.delete(),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    tx.update(taskRef, {
      status: 'running',
      fileOpen: true,
      startedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      reason: 'Gemini Manager ने मौजूदा Master Work List का पहला Pending काम अपने-आप चुना।',
    });
    return { status: 'claimed-first-pending-task', taskId: first.id };
  });
  if (selection.status !== 'claimed-first-pending-task') {
    console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({
      taskLinked: Boolean(selection.taskId), taskCreated: false,
      status: selection.status, draftCreated: selection.draftCreated === true
    }));
    process.exit(0);
  }
  lockSnap = await controlRef.get();
  activeMap = lockSnap.data()?.activeTaskIds;
  activeIds = activeMap && typeof activeMap === 'object' ? Object.values(activeMap) : [];
}
if (activeIds.length !== 1 || typeof activeIds[0] !== 'string') {
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: false, taskCreated: false, status: 'waiting-for-active-task' }));
  process.exit(0);
}
const taskId = activeIds[0];
const taskRef = db.collection('adminWorkRegistry').doc(taskId);
const taskSnap = await taskRef.get();
if (!taskSnap.exists) {
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: false, taskCreated: false, status: 'waiting-for-existing-task' }));
  process.exit(0);
}
const task = taskSnap.data();
console.log('GEMINI_TASK_SELECTED ' + JSON.stringify({id:taskId,title:String(task.title||'').slice(0,180),status:task.status,owner:task.owner}));
const resumableWait = ['waiting-for-quota','waiting-for-secret','waiting-for-provider'].includes(task.agentWaitReason);
if (!(task.status === 'running' || (task.status === 'blocked' && resumableWait)) ||
    task.owner !== 'Gemini' || task.permissionRequired === true) {
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: true, taskCreated: false, status: 'waiting-for-eligible-task' }));
  process.exit(0);
}

const approvedPaths = Array.isArray(task.sourcePaths) ? task.sourcePaths : [];
const safePath = (value) => typeof value === 'string' &&
  /^(lib\/(services|models|screens|widgets)\/[a-z0-9_]+\.dart|test\/[a-z0-9_]+_test\.dart|scripts\/[a-z0-9_]+\.mjs)$/i.test(value) &&
  (value === 'lib/screens/admin_work_registry_screen.dart' || !/manual.?setting|admin.?work.?registry|registry|customer|private|credential|secret/i.test(value));
if (!approvedPaths.length || approvedPaths.length > 30 || approvedPaths.some((item) => !safePath(item))) {
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: true, taskCreated: false, status: 'waiting-for-safe-paths' }));
  process.exit(0);
}

const branchToken = process.env.GH_TOKEN || '';
const repository = process.env.GITHUB_REPOSITORY || '';
if (!branchToken || !repository) {
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: true, taskCreated: false, status: 'waiting-for-github-branch-permission' }));
  process.exit(0);
}
let taskBranch = String(task.branch || '').trim();
if (!taskBranch) taskBranch = 'gemini-task-' + taskId.slice(0, 12);
const api = 'https://api.github.com/repos/' + repository;
const headers = { Accept: 'application/vnd.github+json', Authorization: 'Bearer ' + branchToken, 'X-GitHub-Api-Version': '2022-11-28', 'Content-Type': 'application/json' };
let branchResponse = await fetch(api + '/branches/' + encodeURIComponent(taskBranch), { headers });
if (branchResponse.status === 404) {
  const mainResponse = await fetch(api + '/git/ref/heads/main', { headers });
  if (!mainResponse.ok) throw new Error('Cannot resolve main SHA for the approved Task branch.');
  const mainRef = await mainResponse.json();
  branchResponse = await fetch(api + '/git/refs', { method: 'POST', headers, body: JSON.stringify({ ref: 'refs/heads/' + taskBranch, sha: mainRef.object.sha }) });
  if (!branchResponse.ok && branchResponse.status !== 422) throw new Error('Cannot create the approved isolated Task branch.');
  if (branchResponse.status === 422) {
    const verify = await fetch(api + '/branches/' + encodeURIComponent(taskBranch), { headers });
    if (!verify.ok) throw new Error('Task branch creation collided and could not be verified.');
  }
  console.log('TASK_BRANCH_READY ' + JSON.stringify({ taskId, branch: taskBranch, created: branchResponse.status !== 422 }));
} else if (!branchResponse.ok) {
  throw new Error('Cannot verify the existing approved Task branch.');
} else {
  console.log('TASK_BRANCH_READY ' + JSON.stringify({ taskId, branch: taskBranch, created: false }));
}
await taskRef.update({ branch: taskBranch, updatedAt: FieldValue.serverTimestamp() });

const privatePattern = /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}|\+?\d[\d\s().-]{8,}\d|\b\d{12}\b|\b(?:otp|pin|password|api key|secret|token|service account json|service[_-]?account[_-]?json|private[_-]?key|upi|payment|bank account)\s*[:=]?\s*\S+|\b(?:sk-[A-Za-z0-9]{16,}|AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,})\b/i;
const privateContextPattern = /manual.?setting|registry private record|customer (?:private|personal|email|phone|address|account|record|data)|admin (?:private|personal|email|phone|address|account|record|data)/i;
const safeInstruction = typeof task.agentSafeInstruction === 'string' ? task.agentSafeInstruction.trim() : '';
const safePatch = typeof task.agentSafePatch === 'string' ? task.agentSafePatch : '';
const safeError = typeof task.agentSafeError === 'string' ? task.agentSafeError : '';
if (!safeInstruction || safeInstruction.length > 2000 ||
    safePatch.length > 60000 || safeError.length > 20000 ||
    [safeInstruction, safePatch, safeError].some((value) => privatePattern.test(value) || privateContextPattern.test(value))) {
  const prior = await taskRef.collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
  const sequence = (prior.empty ? 0 : Number(prior.docs[0].data().sequence || 0)) + 1;
  await taskRef.collection('checkpoints').add({
    taskId, sequence,
    summary: 'Agent input failed the private-data or safe-size check; no Task content was sent to an Agent.',
    nextStep: 'Admin must provide a shorter non-private instruction and only a changed code hunk or sanitized error.',
    filesChanged: [], testsPassed: [], testsFailed: [],
    buildNumber: 'not-run', buildStatus: 'not-run',
    lastError: 'waiting-for-safe-instruction',
    currentAgent: 'Gemini Manager', nextAgent: 'Admin',
    createdAt: FieldValue.serverTimestamp(),
  });
  await taskRef.update({
    status: 'blocked',
    agentWaitReason: 'waiting-for-safe-instruction',
    reason: 'Task निर्देश या patch में निजी/Manual Setting/Registry संदर्भ या असुरक्षित आकार मिला। कोई जानकारी Agent को नहीं भेजी गई; उसी Task का सुरक्षित निर्देश सुधारें।',
    updatedAt: FieldValue.serverTimestamp(),
  });
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: true, taskCreated: false, status: 'waiting-for-safe-instruction' }));
  process.exit(0);
}

const context = [
  'Admin-approved safe instruction (only):',
  safeInstruction,
  'Worker output contract: return only the smallest unified diff for an approved path, never a whole file. Include exact existing-line context. If source context is insufficient, return NEEDS_CONTEXT and do not guess. Do not add unrelated features or private data.',
  'Approved source paths: ' + approvedPaths.join(', '),
].join('\n');
const contextBytes = Buffer.byteLength(context, 'utf8');
const packetBudget = 8000 - contextBytes - 100;
if (packetBudget < 512) {
  const prior = await taskRef.collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
  const sequence = (prior.empty ? 0 : Number(prior.docs[0].data().sequence || 0)) + 1;
  await taskRef.collection('checkpoints').add({
    taskId, sequence,
    summary: 'Safe Task context is too large for the 8,000-byte packet limit; no private data was sent.',
    nextStep: 'Admin must shorten the safe instruction or reduce approved paths; same Task only.',
    filesChanged: [], testsPassed: [], testsFailed: [],
    buildNumber: 'not-run', buildStatus: 'not-run',
    lastError: 'waiting-for-safe-instruction',
    currentAgent: 'Gemini Manager', nextAgent: 'Admin',
    createdAt: FieldValue.serverTimestamp(),
  });
  await taskRef.update({
    status: 'blocked',
    agentWaitReason: 'waiting-for-safe-instruction',
    reason: 'सुरक्षित निर्देश और स्वीकृत paths 8,000-byte packet सीमा में नहीं समा रहे। केवल उसी Task का सुरक्षित विवरण छोटा करें; निजी जानकारी नहीं भेजी गई।',
    updatedAt: FieldValue.serverTimestamp(),
  });
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: true, taskCreated: false, status: 'waiting-for-safe-instruction' }));
  process.exit(0);
}
const payloadChunks = [];
for (const [label, value] of [
  ['Changed patch only (no whole files):', safePatch],
  ['Exact sanitized error only:', safeError],
]) {
  if (!value) continue;
  const labelBytes = Buffer.byteLength(label + '\n', 'utf8');
  const pieces = packetizeSafeParts([value], packetBudget - labelBytes);
  for (const piece of pieces) payloadChunks.push(label + '\n' + piece);
}
if (!payloadChunks.length) {
  payloadChunks.push('No patch or error supplied. Return a minimal unified diff only if it can be proven from the safe instruction; otherwise return NEEDS_CONTEXT.');
}
const packets = payloadChunks.map((chunk, index) => [
  context,
  'Packet ' + (index + 1) + '/' + payloadChunks.length + ':',
  chunk,
].join('\n'));
if (packets.some((packet) => Buffer.byteLength(packet, 'utf8') > 8000)) {
  throw new Error('Agent packet exceeded the 8,000-byte safety cap.');
}
const latestSnap = await taskRef.collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
const latest = latestSnap.empty ? null : latestSnap.docs[0].data();
const packetMatch = String(latest?.nextStep || '').match(/packetIndex=(\d+)/);
const packetIndex = task.agentWaitReason === 'build-failure' ? 0 : (packetMatch ? Number(packetMatch[1]) : 0);
const providerIndex = latest?.lastError === 'agent-handoff'
  ? Math.max(0, PROVIDER_ORDER.findIndex((provider) => provider.id === latest.nextAgent)) : 0;
let sequence = Number(latest?.sequence || 0);

const saveCheckpoint = async (state) => {
  sequence += 1;
  const nextIndex = Number(state.nextProviderIndex || 0);
  const nextPacket = Number(state.nextPacketIndex || 0);
  const waiting = ['waiting-for-quota','waiting-for-secret','waiting-for-provider','waiting-for-safe-instruction','waiting-for-admin','blocked'].includes(state.status);
  const nextAgent = state.status === 'waiting-for-admin' ? 'wait-for-admin' : (nextIndex < PROVIDER_ORDER.length ? PROVIDER_ORDER[nextIndex].id : 'wait-for-admin');
  const reason = state.status === 'waiting-for-admin'
    ? 'कामगारों का सुरक्षित परिणाम उसी Task के Checkpoint में सेव है। Gemini Manager/Admin की अंतिम जाँच तक वही Task रुका है; नया Task नहीं बनाया गया।'
    : state.status === 'waiting-for-quota'
      ? 'उपलब्ध कामगारों की सीमा समाप्त हुई। उसी Task का Checkpoint सेव है; अगली उपलब्ध सीमा पर वही पैकेट आगे चलेगा।'
      : state.status === 'waiting-for-secret'
        ? 'जिन कामगारों की Secret Key उपलब्ध नहीं है उन्हें छोड़ा गया। कोई API Key चैट में नहीं माँगी गई; वही Task सुरक्षित प्रतीक्षा में है।'
        : state.status === 'waiting-for-provider'
          ? 'कामगार सेवा उपलब्ध नहीं हुई। उसी Task का Checkpoint सुरक्षित है; अगली निगरानी में वही पैकेट आगे चलेगा।'
          : 'Agent कार्य सुरक्षित रूप से रुका; कोई नया Task नहीं बनाया गया।';
  await taskRef.collection('checkpoints').add({
    taskId, sequence,
    summary: typeof state.resultSummary === 'string' && !privatePattern.test(state.resultSummary)
      ? state.resultSummary.slice(0, 3000)
      : 'Agent checkpoint saved; private registry/customer/admin data was not copied.',
    nextStep: 'Continue same Task; packetIndex=' + nextPacket + '; providerIndex=' + nextIndex + '; ' + (waiting ? 'waiting' : 'handoff'),
    filesChanged: [], testsPassed: [], testsFailed: [],
    buildNumber: 'not-run', buildStatus: 'not-run',
    lastError: waiting ? String(state.status || 'waiting') : (nextIndex > 0 ? 'agent-handoff' : ''),
    currentAgent: nextAgent, nextAgent,
    createdAt: FieldValue.serverTimestamp(),
  });
  if (waiting) {
    await taskRef.update({
      status: 'blocked',
      agentWaitReason: state.status,
      ...(state.status === 'waiting-for-admin' && typeof state.resultSummary === 'string' && !privatePattern.test(state.resultSummary)
        ? { agentWorkerProposal: state.resultSummary.slice(0, 20000), agentManagerReviewPending: true }
        : {}),
      reason,
      updatedAt: FieldValue.serverTimestamp(),
    });
  } else {
    await taskRef.update({
      status: 'running',
      agentWaitReason: FieldValue.delete(),
      reason: 'उसी Task के अगले सुरक्षित पैकेट पर काम जारी है।',
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
};

await taskRef.update({
  status: 'running',
  ...(task.agentWaitReason === 'build-failure' ? {} : { agentWaitReason: FieldValue.delete() }),
  updatedAt: FieldValue.serverTimestamp(),
});
const result = await runAgentFailover({
  input: packets,
  loadCheckpoint: async () => ({ nextProviderIndex: providerIndex, nextPacketIndex: packetIndex }),
  saveCheckpoint,
});
console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({
  taskLinked: true, taskCreated: false, approvedPathCount: approvedPaths.length,
  packetCount: packets.length, maxPacketBytes: Math.max(...packets.map((packet) => Buffer.byteLength(packet, 'utf8'))),
  status: result.status, provider: result.provider || null,
  checkpointSequence: sequence,
}));
