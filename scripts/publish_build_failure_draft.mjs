import { createHash } from 'node:crypto';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { buildFailureDraftPayload } from './build_failure_draft_contract.mjs';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!raw) throw new Error('Firebase Admin credential missing; no Draft was written.');
let serviceAccount;
try { serviceAccount = JSON.parse(raw); }
catch { serviceAccount = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (serviceAccount.project_id !== projectId) throw new Error('Firebase Admin project mismatch.');
initializeApp({ credential: cert(serviceAccount), projectId });
const db = getFirestore();

const summary = String(process.env.GEMINI_SUMMARY || '').trim();
function parseDiagnosis(value) {
  const candidates = [value, value.match(/```(?:json)?\s*([\s\S]*?)\s*```/)?.[1]];
  for (const candidate of candidates) {
    if (!candidate) continue;
    const start = candidate.indexOf('{'), end = candidate.lastIndexOf('}');
    if (start < 0 || end <= start) continue;
    try {
      const parsed = JSON.parse(candidate.slice(start, end + 1));
      if (parsed && typeof parsed === 'object') return parsed;
    } catch {}
  }
  return {};
}
const diagnosis = parseDiagnosis(summary);
const textField = (key, fallback, max = 1200) => {
  const value = diagnosis[key];
  return (typeof value === 'string' && value.trim() ? value.trim() : fallback).slice(0, max);
};
const lock = await db.doc('adminWorkRegistryControl/current').get();
const active = lock.exists && lock.data()?.activeTaskIds && typeof lock.data().activeTaskIds === 'object'
  ? Object.values(lock.data().activeTaskIds) : [];
if (active.length !== 1 || typeof active[0] !== 'string') {
  throw new Error('No unique active Master Work List Task; refusing to attach a failure to a guessed task.');
}
const taskId = active[0];
const taskRef = db.collection('adminWorkRegistry').doc(taskId);
if (!(await taskRef.get()).exists) throw new Error('The active Task record is missing; no Draft was written.');
const runId = String(process.env.GITHUB_RUN_ID || 'unknown');
const runNumber = String(process.env.BUILD_RUN_NUMBER || 'unknown');
const draftId = createHash('sha256').update('build-failure|' + runId + '|' + taskId).digest('hex').slice(0, 32);
const file = textField('file', 'Log में एक निश्चित source file नहीं मिली.', 300);
const error = textField('error', 'Gemini ने Log से निश्चित Error field नहीं निकाली.', 5000);
const logEvidence = textField('logEvidence', 'Build job log का विश्लेषण हुआ; exact excerpt उपलब्ध नहीं निकला.', 6000);
const attempts = textField('attempts', 'इस recovery run में कोई code edit नहीं किया गया; Gemini CLI read-only mode में है.', 2000);
const blocker = textField('blocker', 'स्वचालित source edit/commit अधिकार इस recovery workflow में सक्षम नहीं हैं.', 2000);
const solution = textField('solution', 'Admin समीक्षा के बाद उसी Task में सुरक्षित सुधार, संबंधित Test और नया Build चलाएँ.', 2000);
const details = [
  'Build run: #' + runNumber + ' (run ID ' + runId + ')',
  'Task: existing Master Work List Task; no new Task created.',
  'File: ' + file,
  'Error: ' + error,
  'Log evidence: ' + logEvidence,
  'Attempts: ' + attempts,
  'Blocker: ' + blocker,
  'Proposed solution: ' + solution,
].join('\n').slice(0, 3000);
const draft = {
  id: draftId,
  title: 'Build #' + runNumber + ' विफलता — उसी Task की जाँच',
  details,
  category: 'Testing & Quality',
  cost: '0',
  costType: 'मुफ्त',
  createdAt: new Date().toISOString(),
  status: 'pending',
  agentName: 'Build Failure Recovery',
  auditIdentity: draftId,
  sourcePaths: file.match(/^[\w./-]+\.(dart|js|mjs|yaml|json)$/) ? [file] : [],
  owner: 'Admin',
  reason: error.slice(0, 1800),
  priority: 'high',
  permissionRequired: false,
  risk: 'यह Draft केवल प्रमाण/समीक्षा है; कोई source file या Build अपने-आप नहीं बदला गया।',
  actionPayload: {
    type: 'record_build_failure',
    ...buildFailureDraftPayload({
      taskId, runId, runNumber, file, error, logEvidence, attempts, blocker, solution,
    }),
  },
};
await db.collection('localAdminDrafts').doc(draftId).create(draft);
console.log('BUILD_FAILURE_DRAFT_CREATED ' + JSON.stringify({
  draftId, runNumber, taskLinked: true, sourceFileIdentified: !file.startsWith('Log में'),
  automaticCodeEdit: false, reason: 'Gemini CLI is read-only; Draft requires Admin review.',
}));
if (process.env.GITHUB_STEP_SUMMARY) {
  const fs = await import('node:fs');
  fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,
    '\n## Build failure evidence\n- Existing Task linked: yes\n- Draft Box card created: yes\n- Automatic code edit: no (Gemini CLI read-only)\n- Admin review required: yes\n');
}
