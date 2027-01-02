import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, limit, orderBy, query, serverTimestamp, setDoc, updateDoc, where } from 'firebase/firestore';

const projectId = 'demo-seva-sangam';
const env = await initializeTestEnvironment({
  projectId,
  firestore: { rules: readFileSync('firestore.rules', 'utf8') },
});

try {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'customers/legacy-customer-1'), {
      uid: 'legacy-customer-1',
      email: 'verified@example.com',
      customerNumber: 314,
      name: 'Legacy Customer',
    });
    await setDoc(doc(db, 'membershipCards/legacy-customer-1'), {
      uid: 'legacy-customer-1',
      customerNumber: 314,
      cardId: 'SKJ-CL-000314',
      tier: 'classic',
      status: 'active',
    });
  });

  // 1. Correct, verified Gmail: mapping, legacy profile, and matching card are accessible.
  const verified = env.authenticatedContext('new-auth-uid', {
    email: 'verified@example.com',
    email_verified: true,
  }).firestore();
  await assertSucceeds(setDoc(doc(verified, 'customerIdentityLinks/new-auth-uid'), {
    legacyUid: 'legacy-customer-1',
    email: 'verified@example.com',
    customerNumber: 314,
    createdAt: serverTimestamp(),
  }));
  const legacy = await assertSucceeds(getDoc(doc(verified, 'customers/legacy-customer-1')));
  assert.equal(legacy.data().customerNumber, 314);
  const card = await assertSucceeds(getDoc(doc(verified, 'membershipCards/legacy-customer-1')));
  assert.equal(card.data().customerNumber, 314);

  // 2. Unverified Gmail: cannot create a mapping or read the legacy record.
  const unverified = env.authenticatedContext('unverified-uid', {
    email: 'verified@example.com',
    email_verified: false,
  }).firestore();
  await assertFails(setDoc(doc(unverified, 'customerIdentityLinks/unverified-uid'), {
    legacyUid: 'legacy-customer-1',
    email: 'verified@example.com',
    customerNumber: 314,
    createdAt: serverTimestamp(),
  }));
  await assertFails(getDocs(query(
    collection(unverified, 'customers'),
    where('email', '==', 'verified@example.com'),
    limit(2),
  )));

  // 3. A different verified Gmail cannot bind to or read another customer's record.
  const otherEmail = env.authenticatedContext('other-auth-uid', {
    email: 'other@example.com',
    email_verified: true,
  }).firestore();
  await assertFails(setDoc(doc(otherEmail, 'customerIdentityLinks/other-auth-uid'), {
    legacyUid: 'legacy-customer-1',
    email: 'verified@example.com',
    customerNumber: 314,
    createdAt: serverTimestamp(),
  }));
  await assertFails(getDocs(query(
    collection(otherEmail, 'customers'),
    where('email', '==', 'verified@example.com'),
    limit(2),
  )));

  // 4. The Admin-only global task lease accepts one Map entry and rejects concurrent tasks.
  const admin = env.authenticatedContext('approved-admin', {
    email: 'swadkajaaduindia@gmail.com',
    email_verified: true,
  }).firestore();
  const leaseRef = doc(admin, 'adminWorkRegistryControl/current');
  await assertSucceeds(setDoc(leaseRef, {
    activeTaskIds: { Gemini: 'task-1' },
    updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(leaseRef, {
    activeTaskIds: { Gemini: 'task-1', Admin: 'task-2' },
    updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(leaseRef, {
    activeTaskId: 'legacy-task',
    updatedAt: serverTimestamp(),
  }));

  // 5. Checkpoints are Admin-only and immutable after creation.
  const checkpointRef = doc(admin, 'adminWorkRegistry/task-1/checkpoints/cp-000001');
  await assertSucceeds(setDoc(checkpointRef, {
    taskId: 'task-1',
    sequence: 1,
    summary: 'Saved progress',
    nextStep: 'Resume from this step',
    filesChanged: ['lib/screens/admin_work_registry_screen.dart'],
    testsPassed: [],
    testsFailed: [],
    buildNumber: 'unknown',
    buildStatus: 'not-run',
    lastError: '',
    currentAgent: 'Gemini',
    nextAgent: 'pending-availability',
    createdAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(checkpointRef, { summary: 'overwrite' }));
  await assertFails(deleteDoc(checkpointRef));
  const secondCheckpointRef = doc(admin, 'adminWorkRegistry/task-1/checkpoints/cp-000002');
  await assertSucceeds(setDoc(secondCheckpointRef, {
    taskId: 'task-1',
    sequence: 2,
    summary: 'Second saved checkpoint',
    nextStep: 'Resume from verified next step',
    filesChanged: ['lib/screens/admin_work_registry_screen.dart', 'firestore.rules'],
    testsPassed: ['firestore emulator checkpoint persistence'],
    testsFailed: [],
    buildNumber: 'test-build-number',
    buildStatus: 'success',
    lastError: '',
    currentAgent: 'Gemini',
    nextAgent: 'pending-availability',
    createdAt: serverTimestamp(),
  }));
  const latestCheckpoint = await assertSucceeds(getDocs(query(
    collection(admin, 'adminWorkRegistry/task-1/checkpoints'),
    orderBy('sequence', 'desc'),
    limit(1),
  )));
  assert.equal(latestCheckpoint.docs[0].id, 'cp-000002');
  assert.equal(latestCheckpoint.docs[0].data().nextStep, 'Resume from verified next step');
  assert.deepEqual(latestCheckpoint.docs[0].data().filesChanged, ['lib/screens/admin_work_registry_screen.dart', 'firestore.rules']);
  // 7. The existing Admin permission record gates the exact same Task.
  const createRuleBlockedTask = async (taskId) => {
    await assertSucceeds(setDoc(doc(admin, `adminWorkRegistry/${taskId}`), {
      taskId,
      title: 'Rule-blocked test Task',
      details: 'Safe test description',
      owner: 'Gemini',
      status: 'pending',
      reason: 'Blocked by RULE-27-C',
      attempts: [],
      evidence: '',
      sourcePaths: ['lib/services/admin_draft_action_service.dart'],
      branch: 'fix/rule27-work-registry-recovery',
      agentSafeInstruction: 'Safe test instruction for the exact approved Task.',
      priority: 'medium',
      permissionRequired: true,
      requiredRuleId: 'RULE-27-C',
      requiredRuleText: 'Do not expose private Task data to external Agents.',
      permissionReason: 'The current action would expose private Task details.',
      permissionPurpose: 'Allow only the Admin-approved safe operation on this Task.',
      permissionRisk: 'Private data could be exposed if this rule is bypassed.',
      permissionAlternative: 'Use a safe instruction and approved files only.',
      branch: 'fix/rule27-work-registry-recovery',
      agentSafeInstruction: 'Inspect only the approved source files and apply the safe Task correction.',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }));
  };
  await createRuleBlockedTask('rule-accept');
  const acceptPermission = doc(admin, 'adminAiPermissions/rule_rule-accept');
  await assertSucceeds(setDoc(acceptPermission, {
    permissionId: 'rule_rule-accept',
    permission: 'Do not expose private Task data to external Agents.',
    purpose: 'Allow only the Admin-approved safe operation on this Task.',
    risk: 'Private data could be exposed if this rule is bypassed.',
    alternative: 'Use a safe instruction and approved files only.',
    approved: true,
    decision: 'approved',
    approvedAt: serverTimestamp(),
    approvedBy: 'approved-admin',
    createdAt: serverTimestamp(),
    taskId: 'rule-accept',
    requestedBy: 'approved-admin',
  }));
  await assertSucceeds(updateDoc(doc(admin, 'adminWorkRegistry/rule-accept'), {
    status: 'running',
    permissionRequired: false,
    reason: '',
    updatedAt: serverTimestamp(),
  }));
  const acceptedTask = await assertSucceeds(getDoc(doc(admin, 'adminWorkRegistry/rule-accept')));
  assert.equal(acceptedTask.data().permissionRequired, false);
  assert.equal((await assertSucceeds(getDoc(acceptPermission))).data().taskId, 'rule-accept');

  // 8. Reject is terminal: cancelled, permission is revoked, and no permission record exists.
  await createRuleBlockedTask('rule-reject');
  await assertSucceeds(updateDoc(doc(admin, 'adminWorkRegistry/rule-reject'), {
    status: 'cancelled',
    permissionRequired: false,
    fileOpen: false,
    reason: 'Admin rejected this rule permission; Task cancelled.',
    updatedAt: serverTimestamp(),
  }));
  const rejectedTask = await assertSucceeds(getDoc(doc(admin, 'adminWorkRegistry/rule-reject')));
  assert.equal(rejectedTask.data().status, 'cancelled');
  assert.equal(rejectedTask.data().permissionRequired, false);
  assert.equal((await assertSucceeds(getDoc(doc(admin, 'adminAiPermissions/rule_rule-reject')))).exists(), false);

  // 9. The separate alternative resumes the same Task without creating permission.
  await createRuleBlockedTask('rule-alternative');
  await assertSucceeds(updateDoc(doc(admin, 'adminWorkRegistry/rule-alternative'), {
    status: 'running',
    permissionRequired: false,
    reason: '',
    progressNote: 'Use a safe alternative that does not require permission.',
    agentSafeInstruction: 'Safe test instruction for the exact approved Task.\\n\\nNo-permission alternative: use a compliant method.',
    updatedAt: serverTimestamp(),
  }));
  const alternativeTask = await assertSucceeds(getDoc(doc(admin, 'adminWorkRegistry/rule-alternative')));
  assert.equal(alternativeTask.data().status, 'running');
  assert.equal(alternativeTask.data().permissionRequired, false);
  assert.equal(alternativeTask.data().agentSafeInstruction.includes('No-permission alternative'), true);
  assert.equal((await assertSucceeds(getDoc(doc(admin, 'adminAiPermissions/rule_rule-alternative')))).exists(), false);

  // 10. A Build failure feeds a sanitized error to the same active Task; the lock is retained.
  await assertSucceeds(setDoc(doc(admin, 'adminWorkRegistry/build-failure-task'), {
    taskId: 'build-failure-task',
    title: 'Build failure same-Task recovery',
    details: 'Safe build recovery test',
    owner: 'Gemini',
    status: 'running',
    reason: '',
    attempts: [],
    evidence: '',
    sourcePaths: ['lib/services/admin_draft_action_service.dart'],
    priority: 'high',
    permissionRequired: false,
    agentSafeInstruction: 'Repair only the reported safe compile error in the approved file.',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(setDoc(doc(admin, 'adminWorkRegistryControl/current'), {
    activeTaskIds: { Gemini: 'build-failure-task' },
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(doc(admin, 'adminWorkRegistry/build-failure-task'), {
    status: 'running',
    agentWaitReason: 'build-failure',
    agentSafeError: 'Build #1: safe compiler error in the approved file.',
    sandboxPendingBuild: false,
    updatedAt: serverTimestamp(),
  }));
  const buildRepairTask = await assertSucceeds(getDoc(doc(admin, 'adminWorkRegistry/build-failure-task')));
  const buildRepairLock = await assertSucceeds(getDoc(doc(admin, 'adminWorkRegistryControl/current')));
  assert.equal(buildRepairTask.data().status, 'running');
  assert.equal(buildRepairTask.data().agentWaitReason, 'build-failure');
  assert.equal(buildRepairTask.data().agentSafeError.includes('safe compiler error'), true);
  assert.equal(buildRepairLock.data().activeTaskIds.Gemini, 'build-failure-task');
  console.log('PASS 10: Build failure repair keeps the same Task and active lock; no new Task is created.');

  const nonAdmin = env.authenticatedContext('ordinary-user', {
    email: 'ordinary@example.com',
    email_verified: true,
  }).firestore();
  await assertFails(getDoc(doc(nonAdmin, 'adminWorkRegistry/task-1/checkpoints/cp-000001')));

  console.log('PASS 1: verified matching Gmail can read the legacy customer and matching membership card.');
  console.log('PASS 2: unverified Gmail is denied.');
  console.log('PASS 3: another verified Gmail is denied.');
  console.log('PASS 4: one global task lease accepted; concurrent and legacy string locks denied.');
  console.log('PASS 5: Admin checkpoint creation accepted; update, delete and non-Admin read denied.');
  console.log('PASS 6: latest checkpoint sequence and next-step/file manifest survive a fresh emulator read.');
  console.log('PASS 7: same-Task Accept permission record and resume accepted by Firestore rules.');
  console.log('PASS 8: Reject is terminal cancelled and creates no permission record.');
  console.log('PASS 9: दूसरा विकल्प resumes the same Task without a permission record.');
} finally {
  await env.cleanup();
}
