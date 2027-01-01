import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { runAgentFailover, PROVIDER_ORDER } from './agent_provider_runtime.mjs';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!raw) throw new Error('Firebase Admin credential missing; Agent execution stopped.');
let account;
try { account = JSON.parse(raw); } catch { account = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch.');
initializeApp({ credential: cert(account), projectId });
const db = getFirestore();

const lockSnap = await db.doc('adminWorkRegistryControl/current').get();
const activeMap = lockSnap.data()?.activeTaskIds;
const activeIds = activeMap && typeof activeMap === 'object' ? Object.values(activeMap) : [];
if (activeIds.length !== 1 || typeof activeIds[0] !== 'string') {
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: false, taskCreated: false, status: 'waiting-for-active-task' }));
  process.exit(0);
}
const taskId = activeIds[0];
const taskRef = db.collection('adminWorkRegistry').doc(taskId);
const taskSnap = await taskRef.get();
if (!taskSnap.exists) { console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: false, taskCreated: false, status: 'waiting-for-existing-task' })); process.exit(0); }
const task = taskSnap.data();
if (task.status !== 'running' || task.owner !== 'Gemini' || task.permissionRequired === true) {
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({ taskLinked: true, taskCreated: false, status: 'waiting-for-eligible-task' }));
  process.exit(0);
}
const approvedPaths = Array.isArray(task.sourcePaths) ? task.sourcePaths.filter((p) => typeof p === 'string') : [];
if (!approvedPaths.length || approvedPaths.length > 30) throw new Error('Task has no bounded approved sourcePaths.');
const latestSnap = await taskRef.collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
const latest = latestSnap.empty ? null : latestSnap.docs[0].data();
const startIndex = latest?.lastError === 'waiting-for-quota' || latest?.lastError === 'waiting-for-secret'
  ? Math.max(0, PROVIDER_ORDER.findIndex((provider) => provider.id === latest.nextAgent)) : 0;
const candidateNextStep = typeof latest?.nextStep === 'string' ? latest.nextStep.slice(0, 1000) : '';
const safeNextStep = /customer|admin profile|manual.?setting|registry record|email|phone|date of birth|\bpin\b|payment|secret|token/i.test(candidateNextStep) ? '' : candidateNextStep;
const safeInstruction = typeof task.agentSafeInstruction === 'string' ? task.agentSafeInstruction.trim() : '';
const input = [
  'SAFE TASK INSTRUCTION (Admin-approved; no private Task record): ' + safeInstruction,
  'Approved source paths: ' + approvedPaths.join(', '),
  ...(safeNextStep ? ['Previous safe checkpoint next step: ' + safeNextStep] : []),
].join('\n');

let sequence = Number(latest?.sequence || 0);
const saveCheckpoint = async (state) => {
  sequence += 1;
  const nextIndex = Number(state.nextProviderIndex || 0);
  const waiting = ['waiting-for-quota','waiting-for-secret','waiting-for-safe-instruction','waiting-for-admin','blocked'].includes(state.status) || nextIndex >= PROVIDER_ORDER.length;
  const next = waiting ? 'wait-for-admin' : (nextIndex < PROVIDER_ORDER.length ? PROVIDER_ORDER[nextIndex].id : 'wait-for-admin');
  const checkpoint = {
    taskId, sequence,
    summary: typeof state.resultSummary === 'string' && !/customer|admin profile|manual.?setting|registry record|email|phone|date of birth|\bpin\b|payment|secret|token/i.test(state.resultSummary) ? state.resultSummary.slice(0, 3000) : 'Agent response held or failover state saved; no private record data copied.',
    nextStep: state.status === 'waiting-for-admin' ? 'Agent result is saved in this same Task checkpoint; Admin review is required before the same Task resumes.' : (waiting ? 'Task paused; resume the same Task when an eligible Agent credential/quota is available.' : 'Continue the same Task with the next configured Agent.'),
    filesChanged: [], testsPassed: [], testsFailed: [],
    buildNumber: 'not-run', buildStatus: 'not-run',
    lastError: waiting ? String(state.status || 'waiting-for-quota') : '',
    currentAgent: 'Gemini', nextAgent: next,
    createdAt: FieldValue.serverTimestamp(),
  };
  await taskRef.collection('checkpoints').add(checkpoint);
  if (waiting) {
    await taskRef.update({
      status: 'blocked',
      reason: state.status === 'waiting-for-safe-instruction' ? 'बाहरी Agent को भेजने के लिए Admin द्वारा अनुमोदित सुरक्षित निर्देश नहीं मिला। Task उसी ID पर प्रतीक्षा में है; कोई निजी विवरण साझा नहीं हुआ।' : (state.status === 'waiting-for-admin' ? 'Agent का परिणाम उसी Task के Checkpoint में सुरक्षित है। Admin समीक्षा तक वही Task रुका है; नया Task नहीं बनाया गया।' : (state.status === 'blocked' ? 'Agent से सुरक्षित उत्तर नहीं मिला। वही Task Admin समीक्षा की प्रतीक्षा में है; नया Task नहीं बनाया गया।' : 'सभी उपलब्ध Free Agents की API Key या सीमा उपलब्ध नहीं है। वही Task प्रतीक्षा में है; नया Task नहीं बनाया गया।')),
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
};
const safeInstruction = typeof task.agentSafeInstruction === 'string' ? task.agentSafeInstruction.trim() : '';
if (!safeInstruction || safeInstruction.length > 2000 ||
    /customer|admin profile|manual.?setting|registry record|email|phone|date of birth|\bpin\b|payment|secret|token/i.test(safeInstruction)) {
  await saveCheckpoint({ status: 'waiting-for-safe-instruction', nextProviderIndex: 0, history: [] });
  console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({
    taskLinked: true, taskCreated: false, status: 'waiting-for-safe-instruction',
    checkpointSequence: sequence, externalApiCalls: 0,
  }));
  process.exit(0);
}
const result = await runAgentFailover({
  input,
  loadCheckpoint: async () => startIndex > 0
    ? { nextProviderIndex: startIndex, history: [] }
    : null,
  saveCheckpoint,
});
console.log('TASK_AGENT_FAILOVER ' + JSON.stringify({
  taskLinked: true, taskCreated: false, approvedPathCount: approvedPaths.length,
  status: result.status, provider: result.provider || null,
  checkpointSequence: sequence,
}));
