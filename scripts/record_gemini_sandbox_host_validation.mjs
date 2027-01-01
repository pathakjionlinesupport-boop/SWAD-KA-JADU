import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { readFile } from 'node:fs/promises';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!raw) throw new Error('Firebase Admin credential missing; Host validation was not recorded.');
let account;
try { account = JSON.parse(raw); } catch { account = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch.');
initializeApp({ credential: cert(account), projectId });
const db = getFirestore();
const taskId = process.env.TASK_ID || '';
const taskBranch = process.env.TASK_BRANCH || '';
const eventBranch = process.env.EVENT_HEAD_BRANCH || '';
if (!taskId || !taskBranch || taskBranch === 'main' || taskBranch !== eventBranch) {
  throw new Error('Task ID/branch binding failed; Host validation was not recorded.');
}
const changed = (await readFile(process.env.CHANGED_FILES_FILE, 'utf8'))
  .split(/\r?\n/).map((value) => value.trim()).filter(Boolean);
if (!changed.length || changed.length > 30) throw new Error('Approved changed-file list is empty or exceeds the safe limit.');
const lock = (await db.doc('adminWorkRegistryControl/current').get()).data() || {};
const active = lock.activeTaskIds && typeof lock.activeTaskIds === 'object' ? Object.values(lock.activeTaskIds) : [];
if (active.length !== 1 || active[0] !== taskId) throw new Error('The exact Task is no longer the single active Registry Task.');
const taskRef = db.collection('adminWorkRegistry').doc(taskId);
const taskSnap = await taskRef.get();
if (!taskSnap.exists) throw new Error('Same Task record is missing.');
const task = taskSnap.data();
if (task.status !== 'blocked' || task.sandboxPendingBuild !== true || task.branch !== taskBranch) {
  throw new Error('Task is not waiting for Host validation on this exact branch.');
}
const approved = Array.isArray(task.sourcePaths) ? task.sourcePaths : [];
const safePath = (value) => /^(lib\/(services|models|screens|widgets)\/[a-z0-9_]+\.dart|test\/[a-z0-9_]+_test\.dart|scripts\/[a-z0-9_]+\.mjs)$/i.test(value) && (value === 'lib/screens/admin_work_registry_screen.dart' || !/manual.?setting|admin.?work.?registry|registry|customer|private|credential|secret/i.test(value));
if (changed.some((file) => !approved.includes(file) || !safePath(file))) {
  throw new Error('Host changed-file list includes a path not approved by the same Task.');
}
const latest = await taskRef.collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
const sequence = (latest.empty ? 0 : Number(latest.docs[0].data().sequence || 0)) + 1;
await taskRef.collection('checkpoints').add({
  taskId, sequence,
  summary: 'Host Flutter analysis and tests passed for the approved Sandbox changes.',
  nextStep: 'Only the same Task branch is eligible for push. The next APK Build will verify the new commit; Admin can resume this same Task after review.',
  filesChanged: changed,
  testsPassed: ['flutter analyze --no-pub', 'flutter test --no-pub'],
  testsFailed: [],
  buildNumber: String(process.env.BUILD_RUN_NUMBER || 'not-run'),
  buildStatus: 'not-run',
  lastError: '',
  currentAgent: 'Gemini',
  nextAgent: 'Admin',
  createdAt: FieldValue.serverTimestamp(),
});
await taskRef.update({
  status: 'blocked',
  sandboxPendingBuild: true,
  reason: 'Host flutter analyze और flutter test सफल हुए। बदलाव केवल उसी Task Branch पर push होंगे; नया APK Build Admin समीक्षा तक Task को उसी ID पर प्रतीक्षा में रखेगा।',
  updatedAt: FieldValue.serverTimestamp(),
});
console.log('GEMINI_HOST_VALIDATION ' + JSON.stringify({
  taskLinked: true, taskCreated: false, sameBranch: true,
  changedFiles: changed.length, testsPassed: 2, checkpointSequence: sequence,
}));
