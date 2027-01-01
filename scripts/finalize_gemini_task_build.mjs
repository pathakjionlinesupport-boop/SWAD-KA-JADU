import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!raw) throw new Error('Firebase Admin credential missing; same-Task Build finalization stopped.');
let account;
try { account = JSON.parse(raw); } catch { account = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch.');
initializeApp({ credential: cert(account), projectId });
const db = getFirestore();
const branch = process.env.TASK_BRANCH || '';
const eventBranch = process.env.EVENT_HEAD_BRANCH || '';
const buildSha = process.env.EVENT_HEAD_SHA || '';
const buildNumber = String(process.env.BUILD_RUN_NUMBER || '');
if (!branch || branch === 'main' || branch !== eventBranch || !/^[a-f0-9]{40}$/i.test(buildSha) || !/^\d+$/.test(buildNumber) ||
    process.env.BUILD_CONCLUSION !== 'success') {
  throw new Error('Successful Build event is not bound to the exact Task branch.');
}
const lock = (await db.doc('adminWorkRegistryControl/current').get()).data() || {};
const active = lock.activeTaskIds && typeof lock.activeTaskIds === 'object' ? Object.values(lock.activeTaskIds) : [];
if (active.length !== 1 || typeof active[0] !== 'string') {
  console.log('TASK_BUILD_FINALIZE ' + JSON.stringify({ finalized: false, reason: 'no-single-active-task' }));
  process.exit(0);
}
const taskId = active[0];
const taskRef = db.collection('adminWorkRegistry').doc(taskId);
const taskSnap = await taskRef.get();
if (!taskSnap.exists) {
  console.log('TASK_BUILD_FINALIZE ' + JSON.stringify({ finalized: false, taskId, reason: 'active-task-record-missing' }));
  process.exit(0);
}
const task = taskSnap.data();
if (task.status !== 'blocked' || task.sandboxPendingBuild !== true || task.branch !== branch ||
    task.owner !== 'Gemini' || task.permissionRequired === true || task.agentManagerReviewPending !== false) {
  console.log('TASK_BUILD_FINALIZE ' + JSON.stringify({ finalized: false, taskId, reason: 'not-waiting-for-this-build' }));
  process.exit(0);
}
const checkpoints = await taskRef.collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
if (checkpoints.empty) {
  console.log('TASK_BUILD_FINALIZE ' + JSON.stringify({ finalized: false, taskId, reason: 'host-validation-checkpoint-missing' }));
  process.exit(0);
}
const latest = checkpoints.docs[0].data();
const tests = Array.isArray(latest.testsPassed) ? latest.testsPassed : [];
if (!tests.includes('flutter analyze --no-pub') || !tests.includes('flutter test --no-pub')) {
  console.log('TASK_BUILD_FINALIZE ' + JSON.stringify({ finalized: false, taskId, reason: 'host-tests-not-proven-in-checkpoint' }));
  process.exit(0);
}
const sequence = Number(latest.sequence || 0) + 1;
await taskRef.collection('checkpoints').add({
  taskId, sequence,
  summary: 'The same Task Branch completed its full APK Build successfully. No new Task or checkpoint collection was created.',
  nextStep: 'Gemini Manager final review and Admin phone approval are required before this same Task is marked done.',
  filesChanged: Array.isArray(latest.filesChanged) ? latest.filesChanged : [],
  testsPassed: [...new Set([...tests, 'full APK Build #' + buildNumber + ' succeeded'])],
  testsFailed: [],
  buildNumber, buildStatus: 'success', lastError: '',
  currentAgent: 'Gemini Manager', nextAgent: 'Admin',
  createdAt: FieldValue.serverTimestamp(),
});
await taskRef.update({
  status: 'blocked',
  sandboxPendingBuild: false,
  agentWaitReason: 'waiting-for-admin',
  reason: 'उसी Task Branch का पूरा APK Build सफल हुआ। Gemini Manager की अंतिम समीक्षा और Admin की फोन-जाँच बाकी है; अभी Task done नहीं माना गया।',
  updatedAt: FieldValue.serverTimestamp(),
});
console.log('TASK_BUILD_FINALIZE ' + JSON.stringify({
  finalized: true, taskId, sameBranch: true, buildNumber,
  buildStatus: 'success', checkpointSequence: sequence, taskCreated: false,
}));
