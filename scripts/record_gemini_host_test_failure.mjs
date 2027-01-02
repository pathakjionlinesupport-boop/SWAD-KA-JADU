import { readFile } from 'node:fs/promises';
import { initializeApp, cert } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

const taskId = process.env.TASK_ID || '';
const branch = process.env.TASK_BRANCH || '';
const eventBranch = process.env.EVENT_HEAD_BRANCH || '';
const logFile = process.env.ERROR_LOG_FILE || '';
const rawCredential = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!taskId || !branch || branch === 'main' || branch !== eventBranch || !logFile || !rawCredential) {
  throw new Error('Host failure recovery scope is incomplete; no Task was changed.');
}
let account;
try { account = JSON.parse(rawCredential); } catch { account = JSON.parse(Buffer.from(rawCredential, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch.');
initializeApp({ credential: cert(account), projectId });
const db = getFirestore();

let raw = '';
try { raw = await readFile(logFile, 'utf8'); } catch {}
const sanitize = (value) => value
  .replace(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi, '[REDACTED_EMAIL]')
  .replace(/(?<!\d)(?:\+?\d[\d\s().-]{7,}\d)(?!\d)/g, '[REDACTED_NUMBER]')
  .replace(/\b\d{12}\b/g, '[REDACTED_NUMBER]')
  .replace(/\bupi\s*[:=]\s*\S+/gi, '[REDACTED_PAYMENT]')
  .replace(/\b(?:bank account|account number)\s*[:=]\s*\d{8,}/gi, '[REDACTED_ACCOUNT]')
  .replace(/\b(?:AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{16,}|AKIA[A-Z0-9]{16})\b/g, '[REDACTED_SECRET]')
  .replace(/(?:api[_-]?key|token|password|secret|private[_-]?key|service[_-]?account[_-]?json)\s*[=:]\s*\S+/gi, '[REDACTED_SECRET]')
  .replace(/["']?(?:private_key|client_secret|service_account_json)["']?\s*:\s*["'][^"']+["']/gi, '"[REDACTED_SECRET]"')
const safeLog = sanitize(raw);
const lines = safeLog.split(/\r?\n/);
const selected = [];
const seen = new Set();
for (let i = 0; i < lines.length; i += 1) {
  if (!/(error|failed|failure|exception|expected|actual|warning|unhandled|test.*fail|some tests failed)/i.test(lines[i])) continue;
  for (let j = Math.max(0, i - 2); j <= Math.min(lines.length - 1, i + 2); j += 1) {
    const line = lines[j].trim();
    if (line && !seen.has(line)) { seen.add(line); selected.push(line); }
  }
}
const evidence = (selected.length ? selected.join('\n') : safeLog).slice(0, 18000);
if (!evidence.trim()) throw new Error('Host test failure log is empty; Task was not resumed.');

const taskRef = db.collection('adminWorkRegistry').doc(taskId);
const controlRef = db.collection('adminWorkRegistryControl').doc('current');
const prior = await taskRef.collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
const sequence = (prior.empty ? 0 : Number(prior.docs[0].data().sequence || 0)) + 1;
const checkpointRef = taskRef.collection('checkpoints').doc();
await db.runTransaction(async (tx) => {
  const [controlSnap, taskSnap] = await Promise.all([tx.get(controlRef), tx.get(taskRef)]);
  if (!taskSnap.exists) throw new Error('Same Task record missing.');
  const active = controlSnap.data()?.activeTaskIds || {};
  if (Object.keys(active).length !== 1 || active.Gemini !== taskId) throw new Error('Active Task lock changed; recovery refused.');
  const task = taskSnap.data();
  if (task.status !== 'blocked' || task.sandboxPendingBuild !== true ||
      task.agentManagerReviewPending !== false || task.branch !== branch ||
      task.owner !== 'Gemini' || task.permissionRequired === true) {
    throw new Error('Task is not the exact failed Host-validation Task; recovery refused.');
  }
  tx.set(checkpointRef, {
    taskId, sequence,
    summary: 'Host Flutter validation failed; sanitized complete error scan attached to the same Task.',
    nextStep: 'Workers must repair all reported Host errors together, then Gemini Manager rechecks.',
    filesChanged: [], testsPassed: [],
    testsFailed: ['Host dependency/analyze/test validation'],
    buildNumber: 'not-run', buildStatus: 'not-run',
    lastError: 'build-failure',
    currentAgent: 'Gemini Manager', nextAgent: 'Groq',
    createdAt: FieldValue.serverTimestamp(),
  });
  tx.update(taskRef, {
    status: 'running',
    agentWaitReason: 'build-failure',
    agentSafeError: evidence,
    agentManagerReviewPending: false,
    sandboxPendingBuild: false,
    reason: 'Host Flutter validation failed; all detected errors were scanned and attached to this same Task.',
    updatedAt: FieldValue.serverTimestamp(),
  });
});
console.log('HOST_TEST_FAILURE_RECORDED ' + JSON.stringify({ taskLinked: true, taskCreated: false, checkpointSequence: sequence, evidenceCharacters: evidence.length }));
