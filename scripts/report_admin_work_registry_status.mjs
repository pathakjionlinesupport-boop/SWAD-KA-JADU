import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { appendFileSync } from 'node:fs';

const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!raw) throw new Error('Firebase Admin credential is missing; no Registry data was read.');
let serviceAccount;
try { serviceAccount = JSON.parse(raw); }
catch { serviceAccount = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
if (serviceAccount.project_id !== projectId) throw new Error('Firebase Admin project mismatch.');
initializeApp({ credential: cert(serviceAccount), projectId });
const db = getFirestore();

// Project only non-private fields required for aggregate status counts.
// Never pass Registry records, IDs, titles, owner data or checkpoints to Gemini.
const snapshot = await db.collection('adminWorkRegistry')
  .select('title', 'status', 'evidence', 'duplicateGroupId', 'workGroupId', 'canonicalWorkId')
  .get();
const unique = new Map();
for (const doc of snapshot.docs) {
  const d = doc.data();
  const group = String(d.duplicateGroupId || d.workGroupId || d.canonicalWorkId || '').trim();
  const normalizedTitle = String(d.title || '').toLowerCase()
    .replace(/[^a-z0-9\u0900-\u097f]+/g, ' ').trim();
  const key = group ? 'group:' + group : (normalizedTitle ? 'title:' + normalizedTitle : 'record:' + doc.id);
  if (!unique.has(key)) unique.set(key, d);
}
const counts = { total: unique.size, green: 0, yellow: 0, red: 0, waiting: 0 };
for (const d of unique.values()) {
  const status = String(d.status || 'pending');
  if (status === 'done' && typeof d.evidence === 'string' && d.evidence.trim()) counts.green++;
  else if (status === 'running') counts.yellow++;
  else if (status === 'blocked') counts.red++;
  else counts.waiting++;
}
const lock = await db.doc('adminWorkRegistryControl/current').get();
const active = lock.exists && lock.data()?.activeTaskIds && typeof lock.data().activeTaskIds === 'object'
  ? Object.values(lock.data().activeTaskIds) : [];
if (active.length > 1) throw new Error('Global task lock invariant violated; runner stopped.');
let checkpoint = { found: false, sequence: null, buildStatus: 'unknown' };
if (active.length === 1 && typeof active[0] === 'string') {
  const latest = await db.collection('adminWorkRegistry').doc(active[0])
    .collection('checkpoints').orderBy('sequence', 'desc').limit(1).get();
  if (!latest.empty) {
    const d = latest.docs[0].data();
    checkpoint = { found: true, sequence: Number(d.sequence) || 0, buildStatus: String(d.buildStatus || 'unknown') };
  }
}
const report = {
  checkedAt: new Date().toISOString(),
  counts,
  activeTaskCount: active.length,
  latestCheckpoint: checkpoint,
  execution: active.length === 0
    ? 'No active Task; monitoring only.'
    : checkpoint.found
      ? 'Active Task and latest checkpoint found; no verified Free Agent provider is configured, so no code execution was attempted.'
      : 'Active Task found but no checkpoint exists; safe execution is paused.'
};
console.log('ADMIN_WORK_REGISTRY_STATUS ' + JSON.stringify(report));
if (process.env.GITHUB_STEP_SUMMARY) {
  const s = report;
  const lines = [
    '## Admin Master Work List — private aggregate',
    '',
    '- Total: **' + counts.total + '**',
    '- Green: **' + counts.green + '**',
    '- Yellow: **' + counts.yellow + '**',
    '- Red: **' + counts.red + '**',
    '- Waiting: **' + counts.waiting + '**',
    '- Active Task count: **' + s.activeTaskCount + '**',
    '- Latest checkpoint found: **' + (checkpoint.found ? 'yes' : 'no') + '**',
    '- Latest checkpoint build status: **' + checkpoint.buildStatus + '**',
    '',
    '> Only aggregate counts and checkpoint metadata are emitted. Task IDs, titles, owners, file history, customer/Admin profile data and Manual Setting are not sent to Gemini.'
  ];
  require('node:fs').appendFileSync(process.env.GITHUB_STEP_SUMMARY, lines.join('\n') + '\n');
}
