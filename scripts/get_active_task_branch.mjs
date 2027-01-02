import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { execFileSync } from 'node:child_process';
import { appendFile } from 'node:fs/promises';

const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '';
if (!raw) throw new Error('Firebase Admin credential missing; Task scope lookup stopped.');
let account;
try { account = JSON.parse(raw); } catch { account = JSON.parse(Buffer.from(raw, 'base64').toString('utf8')); }
const projectId = process.env.FIREBASE_PROJECT_ID || 'swad-ka-jadu';
if (account.project_id !== projectId) throw new Error('Firebase project mismatch.');
initializeApp({ credential: cert(account), projectId });
const db = getFirestore();
const lock = (await db.doc('adminWorkRegistryControl/current').get()).data() || {};
const active = lock.activeTaskIds && typeof lock.activeTaskIds === 'object' ? Object.values(lock.activeTaskIds) : [];
if (active.length !== 1 || typeof active[0] !== 'string') {
  console.log('TASK_SCOPE_WAIT no-single-active-task');
  process.exit(0);
}
const taskId = active[0];
const snap = await db.collection('adminWorkRegistry').doc(taskId).get();
if (!snap.exists) {
  console.log('TASK_SCOPE_WAIT missing-task');
  process.exit(0);
}
const task = snap.data();
const taskBranch = typeof task.branch === 'string' ? task.branch : '';
const proposal = typeof task.agentWorkerProposal === 'string' ? task.agentWorkerProposal.trim() : '';
const approvedPaths = Array.isArray(task.sourcePaths) ? task.sourcePaths : [];
const proposalPaths = [...proposal.matchAll(/^\+{3} b(.+)$/gm)].map((match) => match[1].trim()).filter((file) => file.startsWith('/')).map((file) => file.slice(1));
if (task.status !== 'blocked' || task.agentWaitReason !== 'waiting-for-admin' ||
    task.agentManagerReviewPending !== true || task.owner !== 'Gemini' ||
    task.permissionRequired === true || task.sandboxPendingBuild === true ||
    !task.agentSafeInstruction || !proposal || proposal.length > 20000 || !proposalPaths.length || proposalPaths.some((file) => !approvedPaths.includes(file)) || !/(^diff --git|^--- a.|^@@ )/m.test(proposal) ||
    !/^[A-Za-z0-9._/-]{1,120}$/.test(taskBranch) || taskBranch === 'main' ||
    taskBranch.split('/').includes('..')) {
  console.log('TASK_SCOPE_WAIT no-safe-worker-proposal');
  process.exit(0);
}
const ref = execFileSync('git', ['ls-remote', 'origin', 'refs/heads/' + taskBranch], { encoding: 'utf8' }).trim();
const headSha = ref.split(/\s+/)[0] || '';
if (!/^[a-f0-9]{40}$/i.test(headSha)) throw new Error('Task Branch remote head could not be verified.');
const output = process.env.GITHUB_OUTPUT;
if (!output) throw new Error('GITHUB_OUTPUT is required for the Task scope handoff.');
await appendFile(output, 'task_id=' + taskId + '\n');
await appendFile(output, 'task_branch=' + taskBranch + '\n');
await appendFile(output, 'task_head_sha=' + headSha + '\n');
console.log('TASK_SCOPE_READY ' + JSON.stringify({ taskLinked: true, taskCreated: false, branchVerified: true }));
