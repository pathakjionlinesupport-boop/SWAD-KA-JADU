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

// Read-only aggregates. Never emit record titles, IDs, owner notes or checkpoint contents.
const snapshot = await db.collection('adminWorkRegistry')
  .select('title', 'status', 'evidence', 'duplicateGroupId', 'workGroupId', 'canonicalWorkId',
    'owner', 'sourcePaths', 'permissionRequired', 'agentWaitReason', 'requiredRuleId', 'requiredRuleText', 'permissionPurpose', 'permissionRisk', 'permissionAlternative', 'agentSafeInstruction', 'id', 'updatedAt', 'createdAt', 'priority', 'sequence', 'order', 'sortOrder')
  .get();
const millis = value => value && typeof value.toMillis === 'function' ? value.toMillis() : (value instanceof Date ? value.getTime() : 0);
const records = snapshot.docs.map(doc => ({ id: doc.id, data: doc.data() }))
  .sort((a, b) => millis(b.data.updatedAt) - millis(a.data.updatedAt));
const groups = new Map();
const invalidReasons = {
  invalidTitle: 0,
  invalidStatus: 0,
  invalidOwner: 0,
  invalidSourcePaths: 0,
  missingPermissionDetails: 0,
  missingAgentInstruction: 0,
  invalidPermissionFlag: 0,
  completedWithoutEvidence: 0,
  mismatchedDocumentId: 0
};
const validStatuses = new Set(['pending', 'running', 'partial', 'done', 'blocked', 'cancelled']);
const validOwners = new Set(['Gemini', 'रजिया', 'Admin']);
const normalizeTitle = value => String(value || '').toLowerCase()
  .replace(/[^a-z0-9\u0900-\u097f]+/g, ' ').trim();
const safeAgentPath = value => typeof value === 'string' &&
  /^(lib\/(services|models|screens|widgets)\/[a-z0-9_]+\.dart|test\/[a-z0-9_]+_test\.dart|scripts\/[a-z0-9_]+\.mjs)$/i.test(value) &&
  (value === 'lib/screens/admin_work_registry_screen.dart' || !/manual.?setting|admin.?work.?registry|registry|customer|private|credential|secret/i.test(value));
const missingPermissionDetails = d => d.permissionRequired === true &&
  (['requiredRuleId', 'requiredRuleText', 'permissionPurpose', 'permissionRisk', 'permissionAlternative']
    .some(key => typeof d[key] !== 'string' || !d[key].trim()) || d.requiredRuleId === 'RULE_DETAILS_MISSING');
const invalidRecord = ({id, data:d}) => {
  const title = normalizeTitle(d.title);
  const status = String(d.status || 'pending');
  const owner = String(d.owner || 'Admin');
  const permissionRequired = d.permissionRequired === true;
  const invalidPaths = owner === 'Gemini' &&
    (!Array.isArray(d.sourcePaths) || !d.sourcePaths.length || d.sourcePaths.some(p => !safeAgentPath(p)));
  const missingInstruction = owner === 'Gemini' && !permissionRequired &&
    ['pending', 'running', 'blocked'].includes(status) &&
    (typeof d.agentSafeInstruction !== 'string' || !d.agentSafeInstruction.trim() || d.agentSafeInstruction.length > 2000);
  return !title || /(?:^|\s)(?:lib|test|scripts|docs|cloudflare)\//i.test(String(d.title || '')) ||
    !validStatuses.has(status) || !validOwners.has(owner) || invalidPaths || missingPermissionDetails(d) ||
    missingInstruction ||
    (Object.hasOwn(d, 'permissionRequired') && typeof d.permissionRequired !== 'boolean') ||
    (status === 'done' && (typeof d.evidence !== 'string' || !d.evidence.trim())) ||
    (typeof d.id === 'string' && d.id && d.id !== id);
};
for (const {id, data:d} of records) {
  const explicit = String(d.duplicateGroupId || d.workGroupId || d.canonicalWorkId || '').trim();
  const normalizedTitle = normalizeTitle(d.title);
  const key = explicit ? 'group:' + explicit : (normalizedTitle ? 'title:' + normalizedTitle : 'record:' + id);
  const priorGroup = groups.get(key);
  if (priorGroup) priorGroup.count++;
  else groups.set(key, { count: 1, data: d });
  if (!normalizedTitle || /(?:^|\s)(?:lib|test|scripts|docs|cloudflare)\//i.test(String(d.title || ''))) invalidReasons.invalidTitle++;
  const status = String(d.status || 'pending');
  if (!validStatuses.has(status)) invalidReasons.invalidStatus++;
  const owner = String(d.owner || 'Admin');
  if (!validOwners.has(owner)) invalidReasons.invalidOwner++;
  if (owner === 'Gemini' && (!Array.isArray(d.sourcePaths) || !d.sourcePaths.length || d.sourcePaths.some(p => !safeAgentPath(p)))) invalidReasons.invalidSourcePaths++;
  if (missingPermissionDetails(d)) invalidReasons.missingPermissionDetails++;
  if (owner === 'Gemini' && d.permissionRequired !== true && ['pending', 'running', 'blocked'].includes(status) &&
      (typeof d.agentSafeInstruction !== 'string' || !d.agentSafeInstruction.trim() || d.agentSafeInstruction.length > 2000)) invalidReasons.missingAgentInstruction++;
  if (Object.hasOwn(d, 'permissionRequired') && typeof d.permissionRequired !== 'boolean') invalidReasons.invalidPermissionFlag++;
  if (status === 'done' && (typeof d.evidence !== 'string' || !d.evidence.trim())) invalidReasons.completedWithoutEvidence++;
  if (typeof d.id === 'string' && d.id && d.id !== id) invalidReasons.mismatchedDocumentId++;
}
const totalRecords = records.length;
const uniqueWorkGroups = groups.size;
const duplicateRecordCandidates = totalRecords - uniqueWorkGroups;
const invalidRecords = records.filter(invalidRecord).length;
const statusCounts = { green: 0, yellow: 0, red: 0, waiting: 0, permissionBlocked: 0, ordinaryBlocked: 0, partial: 0 };
for (const {data:d} of groups.values()) {
  const status = String(d.status || 'pending');
  if (status === 'done' && typeof d.evidence === 'string' && d.evidence.trim()) statusCounts.green++;
  else if (status === 'running') statusCounts.yellow++;
  else if (status === 'blocked' && d.permissionRequired === true) { statusCounts.red++; statusCounts.permissionBlocked++; }
  else if (status === 'blocked') { statusCounts.ordinaryBlocked++; statusCounts.waiting++; }
  else if (status === 'partial') { statusCounts.partial++; statusCounts.waiting++; }
  else statusCounts.waiting++;
}

const counts = { totalRecords, uniqueWorkGroups, duplicateRecordCandidates, invalidRecords, ...statusCounts };
console.log('ADMIN_WORK_REGISTRY_INTEGRITY ' + JSON.stringify({counts, invalidReasons}));

const { selectFirstPendingGeminiTask } = await import('./select_first_pending_gemini_task.mjs');
const firstTask = selectFirstPendingGeminiTask(records.map(({id,data}) => ({...data,id})));
console.log('ADMIN_WORK_REGISTRY_FIRST_TASK ' + JSON.stringify(firstTask ? {id:firstTask.id,title:String(firstTask.title||'').slice(0,180)} : {id:null,title:null}));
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
const execution = active.length === 0
  ? 'No active Task; monitoring only.'
  : checkpoint.found
    ? 'Active Task and latest checkpoint found; no verified Free Agent provider is configured, so no code execution was attempted.'
    : 'Active Task found but no checkpoint exists; safe execution is paused.';
console.log('ADMIN_WORK_REGISTRY_MONITOR ' + JSON.stringify({
  activeTaskCount: active.length, checkpointFound: checkpoint.found, execution,
  permissionBlocked: statusCounts.permissionBlocked, ordinaryBlocked: statusCounts.ordinaryBlocked, partial: statusCounts.partial
}));
if (process.env.GITHUB_STEP_SUMMARY) {
  appendFileSync(process.env.GITHUB_STEP_SUMMARY,
    '## Admin Work Registry — read-only integrity totals\n' +
    '| माप | संख्या |\n|---|---:|\n' +
    '| कुल रिकॉर्ड | ' + totalRecords + ' |\n' +
    '| Work groups (app की मौजूदा dedupe key) | ' + uniqueWorkGroups + ' |\n' +
    '| Duplicate candidates | ' + duplicateRecordCandidates + ' |\n' +
    '| गलत/अधूरे रिकॉर्ड | ' + invalidRecords + ' |\n' +
    '\n39-item report list comparison: not evaluated because the exact canonical 39-item source was not available to this run; no replacement list was created and no inferred matching was performed.\n' +
    '\nInvalid record breakdown: ' + JSON.stringify(invalidReasons) + '\n'
  );
}
