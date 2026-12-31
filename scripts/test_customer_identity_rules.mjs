import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { collection, doc, getDoc, getDocs, limit, query, serverTimestamp, setDoc, where } from 'firebase/firestore';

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

  console.log('PASS 1: verified matching Gmail can read the legacy customer and matching membership card.');
  console.log('PASS 2: unverified Gmail is denied.');
  console.log('PASS 3: another verified Gmail is denied.');
} finally {
  await env.cleanup();
}
