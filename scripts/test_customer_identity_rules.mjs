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
    buildNumber: '2136',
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
} finally {
  await env.cleanup();
}
