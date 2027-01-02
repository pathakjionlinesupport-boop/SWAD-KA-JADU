import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
const repository = process.env.GITHUB_REPOSITORY || '';
if (!raw || !/^[^/]+\/[^/]+$/.test(repository)) {
  throw new Error('Firebase credentials or repository scope is missing; no Draft was deleted.');
}
let account;
try { account = JSON.parse(raw); }
catch { account = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch; no Draft was deleted.');

const response = await fetch(`https://api.github.com/repos/${repository}/actions/workflows/build.yml/runs?branch=main&status=success&per_page=1`, {
  headers: { Accept: 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28', 'User-Agent': 'SWAD-KA-JADU-obsolete-draft-cleaner' },
});
if (!response.ok) throw new Error(`Could not verify latest successful main Build: HTTP ${response.status}`);
const body = await response.json();
const latestBuild = Number(body.workflow_runs?.[0]?.run_number || 0);
if (!Number.isSafeInteger(latestBuild) || latestBuild <= 0) {
  throw new Error('No successful main Build number was verified; no Draft was deleted.');
}
initializeApp({ credential: cert(account), projectId });
const db = getFirestore();
const snapshot = await db.collection('localAdminDrafts')
  .where('actionPayload.type', '==', 'record_build_failure').get();
let removed = 0;
let kept = 0;
for (const doc of snapshot.docs) {
  const payload = doc.data().actionPayload || {};
  const failedBuild = Number(payload.runNumber || 0);
  if (Number.isSafeInteger(failedBuild) && failedBuild > 0 && failedBuild < latestBuild) {
    await doc.ref.delete();
    removed++;
  } else {
    kept++;
  }
}
const result = { latestSuccessfulMainBuild: latestBuild, obsoleteBuildFailureDraftsRemoved: removed, retainedUnverifiedOrCurrentDrafts: kept };
console.log('OBSOLETE_BUILD_DRAFT_CLEANUP ' + JSON.stringify(result));
if (process.env.GITHUB_STEP_SUMMARY) {
  const fs = await import('node:fs');
  fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY,
    '\n## Obsolete Build-failure Draft cleanup\n- Latest successful main Build: #' + latestBuild +
    '\n- Obsolete Build-failure Drafts removed: ' + removed +
    '\n- Current/unverified Drafts retained: ' + kept + '\n');
}
