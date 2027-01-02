import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { BUILD_FAILURE_DRAFT_TYPE, isObsoleteBuildFailureDraft, matchesBuildFailureRunNumber, readBuildFailureDraftFields } from './build_failure_draft_contract.mjs';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
const repository = process.env.GITHUB_REPOSITORY || '';
const token = process.env.GH_TOKEN || process.env.GITHUB_TOKEN || '';
if (!raw || !/^[^/]+\/[^/]+$/.test(repository) || !token) {
  throw new Error('Firebase credentials, repository scope or GitHub Actions token is missing; no Draft was deleted.');
}
let account;
try { account = JSON.parse(raw); }
catch { account = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch; no Draft was deleted.');

const url = 'https://api.github.com/repos/' + repository + '/actions/workflows/build.yml/runs?branch=main&status=success&per_page=1';
const response = await fetch(url, {
  headers: {
    Accept: 'application/vnd.github+json',
    Authorization: 'Bearer ' + token,
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'SWAD-KA-JADU-obsolete-draft-cleaner',
  },
});
if (!response.ok) {
  throw new Error('Could not verify latest successful main Build: HTTP ' + response.status + '; no Draft was deleted.');
}
const body = await response.json();
const latestBuild = Number(body.workflow_runs?.[0]?.run_number || 0);
if (!Number.isSafeInteger(latestBuild) || latestBuild <= 0) {
  throw new Error('No successful main Build number was verified; no Draft was deleted.');
}

initializeApp({ credential: cert(account), projectId });
const db = getFirestore();
const historyCutoff = new Date();
const expiredHistory = await db.collection('adminDraftActionHistory')
  .where('expiresAt', '<=', historyCutoff).limit(200).get();
if (!expiredHistory.empty) {
  const historyBatch = db.batch();
  for (const doc of expiredHistory.docs) historyBatch.delete(doc.ref);
  await historyBatch.commit();
}
const historyOverCap = await db.collection('adminDraftActionHistory')
  .orderBy('createdAt', 'desc').offset(100).limit(200).get();
if (!historyOverCap.empty) {
  const capBatch = db.batch();
  for (const doc of historyOverCap.docs) capBatch.delete(doc.ref);
  await capBatch.commit();
}
console.log('ADMIN_DRAFT_HISTORY_CLEANUP ' + JSON.stringify({
  expiredRemoved: expiredHistory.size, overCapRemoved: historyOverCap.size, retainedMaximum: 100
}));
const snapshot = await db.collection('localAdminDrafts').get();
const targetEvidence = [2127, 2129].map(runNumber => ({
  draftNumber: runNumber,
  found: false,
  records: [],
}));
const evidenceByDocumentPath = new Map();
// Search every top-level Firestore collection plus every nested localAdminDrafts
// collection. The cleanup itself remains narrowly scoped to pending Build-failure
// Drafts in the existing top-level localAdminDrafts collection.
const topLevelCollections = await db.listCollections();
const topLevelSnapshots = await Promise.all(topLevelCollections.map(collection => collection.get()));
const allEvidenceDocs = new Map();
for (const collectionSnapshot of topLevelSnapshots) {
  for (const doc of collectionSnapshot.docs) allEvidenceDocs.set(doc.ref.path, doc);
}
const nestedDraftSnapshot = await db.collectionGroup('localAdminDrafts').get();
for (const doc of nestedDraftSnapshot.docs) allEvidenceDocs.set(doc.ref.path, doc);

for (const doc of allEvidenceDocs.values()) {
  const draft = doc.data();
  for (const target of targetEvidence) {
    const matchesDocumentId = doc.id === String(target.draftNumber);
    if (!matchesDocumentId && !matchesBuildFailureRunNumber(draft, target.draftNumber)) continue;
    const fields = readBuildFailureDraftFields(draft);
    target.found = true;
    target.records.push({
      documentPath: doc.ref.path,
      documentId: doc.id,
      type: String(fields.type || 'unknown'),
      status: String(draft.status || 'unknown'),
      runNumber: String(fields.runNumber),
      deleted: false,
      matchedBy: matchesDocumentId ? 'document-id' : 'build-run-number',
      reason: 'Found outside the cleanup scope; preserved unless separately verified in the canonical Draft collection.',
    });
    evidenceByDocumentPath.set(doc.ref.path, target.records[target.records.length - 1]);
  }
}
for (const doc of snapshot.docs) {
  const evidence = evidenceByDocumentPath.get(doc.ref.path);
  if (evidence) evidence.reason = 'Canonical localAdminDrafts record; awaiting obsolete Build-failure classification.';
}
let removed = 0;
let retainedBuildFailureDrafts = 0;
for (const doc of snapshot.docs) {
  const draft = doc.data();
  const payload = draft.actionPayload || draft.payload || {};
  const legacyPayload = draft.payload || {};
  const rawFailedBuild = payload.runNumber ?? legacyPayload.runNumber ?? draft.runNumber;
  const failedBuild = Number(rawFailedBuild || 0);
  const isBuildFailure = payload.type === 'record_build_failure' ||
    legacyPayload.type === 'record_build_failure' || draft.type === 'record_build_failure';
  const validBuildNumber = /^\d+$/.test(String(rawFailedBuild ?? '').trim());

  if (draft.status === 'pending' && isBuildFailure && validBuildNumber &&
      Number.isSafeInteger(failedBuild) && failedBuild > 0 && failedBuild < latestBuild &&
      isObsoleteBuildFailureDraft(draft, latestBuild)) {
    await doc.ref.delete();
    removed++;
    const evidence = evidenceByDocumentPath.get(doc.ref.path);
    if (evidence) {
      evidence.deleted = true;
      evidence.reason = 'Obsolete ' + BUILD_FAILURE_DRAFT_TYPE + ' with Build runNumber #' +
        evidence.runNumber + ' and pending status is older than verified successful main Build #' + latestBuild;
    }
  } else if (isBuildFailure) {
    retainedBuildFailureDrafts++;
    const evidence = evidenceByDocumentId.get(doc.id);
    if (evidence) {
      evidence.reason = 'Preserved: not pending or runNumber is missing, invalid, current or newer than latest successful main Build #' + latestBuild;
    }
  } else {
    const evidence = evidenceByDocumentId.get(doc.id);
    if (evidence) {
      evidence.reason = 'Preserved: record type is not ' + BUILD_FAILURE_DRAFT_TYPE;
    }
  }
}

for (const target of targetEvidence) {
  target.reason = !target.found
    ? 'No top-level or nested Firestore document ID or recognized Build runNumber field matches #' + target.draftNumber
    : target.records.map(record => record.reason).join('; ');
}
const result = {
  latestSuccessfulMainBuild: latestBuild,
  obsoleteBuildFailureDraftsRemoved: removed,
  retainedUnverifiedOrCurrentBuildFailureDrafts: retainedBuildFailureDrafts,
  targetDrafts2127And2129: targetEvidence,
};
console.log('OBSOLETE_BUILD_DRAFT_CLEANUP ' + JSON.stringify(result));
if (process.env.GITHUB_STEP_SUMMARY) {
  const fs = await import('node:fs');
  fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,
    '\n## Obsolete Build-failure Draft cleanup\n- Latest successful main Build: #' + latestBuild +
    '\n- Obsolete Build-failure Drafts removed: ' + removed +
    '\n- Current/unverified Build-failure Drafts retained: ' + retainedBuildFailureDrafts +
    '\n- Draft #2127/#2129 by actual Build runNumber fields: ' + JSON.stringify(targetEvidence) + '\n');
}
