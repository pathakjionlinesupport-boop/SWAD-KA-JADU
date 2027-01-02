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

// Read only aggregate/safe fields. No task titles, IDs, owner notes, or private details are emitted.
const snapshot = await db.collection('adminWorkRegistry')
  .select('title', 'status', 'evidence', 'duplicateGroupId', 'workGroupId', 'canonicalWorkId',
    'owner', 'sourcePaths', 'permissionRequired', 'priority', 'details', 'id')
  .get();
const records = snapshot.docs.map(doc => ({ id: doc.id, data: doc.data() }));
const groups = new Map();
const invalidReasons = {
  invalidTitle: 0,
  invalidStatus: 0,
  invalidOwner: 0,
  invalidSourcePaths: 0,
  invalidPermissionFlag: 0,
  completedWithoutEvidence: 0,
  mismatchedDocumentId: 0
};
const validStatuses = new Set(['pending', 'running', 'partial', 'done', 'blocked', 'cancelled']);
const validOwners = new Set(['Gemini', 'रजिया', 'Admin']);
const normalizeTitle = value => String(value || '').toLowerCase()
  .replace(/[^a-z0-9\u0900-\u097f]+/g, ' ').trim().replace(/\s+/g, ' ');
for (const {id, data:d} of records) {
  const explicit = String(d.duplicateGroupId || d.workGroupId || d.canonicalWorkId || '').trim();
  const normalizedTitle = normalizeTitle(d.title);
  const key = explicit ? 'group:' + explicit : (normalizedTitle ? 'title:' + normalizedTitle : 'record:' + id);
  groups.set(key, (groups.get(key) || 0) + 1);
  if (!normalizedTitle || /(?:^|\s)(?:lib|test|scripts|docs|cloudflare)\//i.test(String(d.title || ''))) invalidReasons.missingTitle++;
  const status = String(d.status || 'pending');
  if (!validStatuses.has(status)) invalidReasons.invalidStatus++;
  const owner = String(d.owner || 'Admin');
  if (!validOwners.has(owner)) invalidReasons.invalidOwner++;
  if (owner === 'Gemini' && (!Array.isArray(d.sourcePaths) || !d.sourcePaths.length || d.sourcePaths.some(p => typeof p !== 'string' || !p.trim()))) invalidReasons.invalidSourcePaths++;
  if (Object.hasOwn(d, 'permissionRequired') && typeof d.permissionRequired !== 'boolean') invalidReasons.invalidPermissionFlag++;
  if (status === 'done' && (typeof d.evidence !== 'string' || !d.evidence.trim())) invalidReasons.completedWithoutEvidence++;
  if (typeof d.id === 'string' && d.id && d.id !== id) invalidReasons.mismatchedDocumentId++;
}
const totalRecords = records.length;
const uniqueWorkGroups = groups.size;
const duplicateRecordCandidates = totalRecords - uniqueWorkGroups;
const invalidRecords = records.filter(({id,data:d}) => {
  const title = normalizeTitle(d.title);
  const status = String(d.status || 'pending');
  const owner = String(d.owner || 'Admin');
  return !title || /(?:^|\s)(?:lib|test|scripts|docs|cloudflare)\//i.test(String(d.title || '')) ||
    !validStatuses.has(status) || !validOwners.has(owner) ||
    (owner === 'Gemini' && (!Array.isArray(d.sourcePaths) || !d.sourcePaths.length || d.sourcePaths.some(p => typeof p !== 'string' || !p.trim()))) ||
    (Object.hasOwn(d, 'permissionRequired') && typeof d.permissionRequired !== 'boolean') ||
    (status === 'done' && (typeof d.evidence !== 'string' || !d.evidence.trim())) ||
    (typeof d.id === 'string' && d.id && d.id !== id);
}).length;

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
const counts = { totalRecords, uniqueWorkGroups, duplicateRecordCandidates, invalidRecords };
const report = {
  checkedAt: new Date().toISOString(),
  counts,
  invalidReasons,
  activeTaskCount: active.length,
  latestCheckpoint: checkpoint,
  execution: active.length === 0
    ? 'No active Task; monitoring only.'
    : checkpoint.found
      ? 'Active Task and latest checkpoint found; no verified Free Agent provider is configured, so no code execution was attempted.'
      : 'Active Task found but no checkpoint exists; safe execution is paused.'
};
console.log('ADMIN_WORK_REGISTRY_INTEGRITY ' + JSON.stringify({counts, invalidReasons}));
console.log('ADMIN_WORK_REGISTRY_MONITOR ' + JSON.stringify({
  activeTaskCount: active.length, checkpointFound: checkpoint.found,
  execution: report.execution
}));
if (process.env.GITHUB_STEP_SUMMARY) {
  appendFileSync(process.env.GITHUB_STEP_SUMMARY,
    '## Admin Work Registry — read-only integrity totals\n' +
    '| माप | संख्या |\n|---|---:|\n' +
    '| कुल रिकॉर्ड | ' + totalRecords + ' |\n' +
    '| Work groups (app की मौजूदा dedupe key) | ' + uniqueWorkGroups + ' |\n' +
    '| Duplicate candidates | ' + duplicateRecordCandidates + ' |\n' +
    '| गलत/अधूरे रिकॉर्ड | ' + invalidRecords + ' |\n' +
    '\n39-item report list comparison: exact original 39-item source is not present in the repository; no replacement list was created and no inferred matching was performed.\n' +
    '\nInvalid record breakdown: ' + JSON.stringify(invalidReasons) + '\n'
  );
}
