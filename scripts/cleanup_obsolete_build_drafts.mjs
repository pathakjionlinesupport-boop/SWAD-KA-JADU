import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { BUILD_FAILURE_DRAFT_TYPE, isObsoleteBuildFailureDraft, matchesBuildFailureRunNumber } from './build_failure_draft_contract.mjs';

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
const snapshot = await db.collection('localAdminDrafts').get();
const targetEvidence = [2127, 2129].map(runNumber => ({
  draftNumber: runNumber,
  found: false,
  records: [],
}));
const evidenceByDocumentId = new Map();

for (const doc of snapshot.docs) {
  const draft = doc.data();
  const actionPayload = draft.actionPayload || {};
  for (const target of targetEvidence) {
    if (!matchesBuildFailureRunNumber(actionPayload, target.draftNumber)) continue;
    target.found = true;
    const evidence = {
      documentId: doc.id,
      type: String(actionPayload.type || 'unknown'),
      status: String(draft.status || 'unknown'),
      runNumber: String(actionPayload.runNumber),
      deleted: false,
      reason: 'Not classified for deletion yet',
    };
    target.records.push(evidence);
    evidenceByDocumentId.set(doc.id, evidence);
  }
}

let removed = 0;
let retainedBuildFailureDrafts = 0;
for (const doc of snapshot.docs) {
  const draft = doc.data();
  const actionPayload = draft.actionPayload || {};
  if (isObsoleteBuildFailureDraft(draft, latestBuild)) {
    await doc.ref.delete();
    removed++;
    const evidence = evidenceByDocumentId.get(doc.id);
    if (evidence) {
      evidence.deleted = true;
      evidence.reason = 'Obsolete ' + BUILD_FAILURE_DRAFT_TYPE + ' with actionPayload.runNumber #' +
        evidence.runNumber + ' and pending status is older than verified successful main Build #' + latestBuild;
    }
  } else if (actionPayload.type === BUILD_FAILURE_DRAFT_TYPE) {
    retainedBuildFailureDrafts++;
    const evidence = evidenceByDocumentId.get(doc.id);
    if (evidence) {
      evidence.reason = 'Preserved: status is not pending or runNumber is missing, invalid, current or newer than latest successful main Build #' + latestBuild;
    }
  } else {
    const evidence = evidenceByDocumentId.get(doc.id);
    if (evidence) {
      evidence.reason = 'Preserved: actionPayload.type is not ' + BUILD_FAILURE_DRAFT_TYPE;
    }
  }
}

for (const target of targetEvidence) {
  if (!target.found) {
    target.reason = 'No localAdminDrafts record has actionPayload.runNumber #' + target.draftNumber;
  } else {
    target.reason = target.records.map(record => record.reason).join('; ');
  }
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
    '\n- Draft #2127/#2129 by actionPayload.runNumber: ' + JSON.stringify(targetEvidence) + '\n');
}
