import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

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
if (!response.ok) throw new Error('Could not verify latest successful main Build: HTTP ' + response.status);
const body = await response.json();
const latestBuild = Number(body.workflow_runs?.[0]?.run_number || 0);
if (!Number.isSafeInteger(latestBuild) || latestBuild <= 0) {
  throw new Error('No successful main Build number was verified; no Draft was deleted.');
}

initializeApp({ credential: cert(account), projectId });
const db = getFirestore();
const snapshot = await db.collection('localAdminDrafts').get();
const targetIds = new Set(['2127', '2129']);
const targets = snapshot.docs.filter(doc => {
  const d = doc.data(), p = d.actionPayload || {};
  return [doc.id, d.id, d.draftId, d.draftNumber, d.sequence, p.id, p.draftId, p.draftNumber]
    .some(value => targetIds.has(String(value ?? '').replace(/^#/, '').trim()));
});
const targetEvidence = targets.map(doc => {
  const d = doc.data(), p = d.actionPayload || {};
  return {
    documentId: doc.id,
    draftNumber: String(d.draftNumber ?? d.draftId ?? p.draftNumber ?? p.draftId ?? d.id ?? ''),
    type: String(p.type ?? d.type ?? d.kind ?? d.category ?? 'unknown'),
    status: String(d.status ?? p.status ?? 'unknown'),
    runNumber: Number(p.runNumber || d.runNumber || 0) || null,
    deleted: false,
    reason: 'Not classified for deletion yet',
  };
});

let removed = 0, kept = 0;
const deletedIds = new Set();
for (const doc of snapshot.docs) {
  const d = doc.data(), payload = d.actionPayload || {};
  const failedBuild = Number(payload.runNumber || 0);
  if (payload.type === 'record_build_failure' && Number.isSafeInteger(failedBuild) && failedBuild > 0 && failedBuild < latestBuild) {
    await doc.ref.delete();
    deletedIds.add(doc.id);
    removed++;
  } else if (payload.type === 'record_build_failure') {
    kept++;
  }
}
for (const target of targetEvidence) {
  if (deletedIds.has(target.documentId)) {
    target.deleted = true;
    target.reason = 'Old record_build_failure Draft; failed Build #' + target.runNumber + ' is older than verified successful main Build #' + latestBuild;
  } else if (target.type !== 'record_build_failure') {
    target.reason = 'Preserved: not a Build-failure Draft';
  } else {
    target.reason = 'Preserved: Build number missing, invalid or not older than latest successful main Build';
  }
}
const result = {
  latestSuccessfulMainBuild: latestBuild,
  obsoleteBuildFailureDraftsRemoved: removed,
  retainedUnverifiedOrCurrentBuildFailureDrafts: kept,
  targetDrafts2127And2129: ['2127', '2129'].map(id => targetEvidence.find(x => String(x.draftNumber).replace(/^#/, '').trim() === id || x.documentId === id) || { draftNumber: id, found: false, deleted: false, reason: 'No matching record in localAdminDrafts' }),
};
console.log('OBSOLETE_BUILD_DRAFT_CLEANUP ' + JSON.stringify(result));
if (process.env.GITHUB_STEP_SUMMARY) {
  const fs = await import('node:fs');
  fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,
    '\n## Obsolete Build-failure Draft cleanup\n- Latest successful main Build: #' + latestBuild +
    '\n- Obsolete Build-failure Drafts removed: ' + removed +
    '\n- Current/unverified Build-failure Drafts retained: ' + kept +
    '\n- Draft #2127/#2129 evidence: ' + JSON.stringify(result.targetDrafts2127And2129) + '\n');
}
