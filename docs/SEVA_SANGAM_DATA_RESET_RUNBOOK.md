# SEVA SANGAM — Legacy customer data reset runbook

## Owner authorization

The owner explicitly authorized permanent deletion of all pre-launch customer-related data. Every customer must register again from the beginning. The scope includes payment proofs, UTRs, payment history and complaints. Approved Admin accounts and Admin security must remain.

## Verified Firebase project and protected identities

- Firebase project slug: `swad-ka-jadu` (technical identifier retained for compatibility).
- Firestore rules identify exactly two approved owner Admin email identities:
  - `swadkajaaduindia@gmail.com`
  - `pathakjionlinesupport@gmail.com`
- Protect app configuration and operational settings; do not delete the whole Firestore database.

## Firestore collection inventory from the current rules

| Path | Reset treatment | Reason |
|---|---|---|
| `customers/{uid}` | DELETE all documents | Customer profiles and personal details |
| `orders/{orderId}` and nested `paymentProof/{proofId}` | DELETE recursively | Orders, UTR/payment state and uploaded proofs |
| `cateringBookings/{bookingId}` | DELETE all | Customer event/catering requests |
| `haridwarTravelBookings/{bookingId}` | DELETE all | Customer travel requests |
| `specialServiceBookings/{bookingId}` | DELETE all | Customer service requests |
| `serviceWorkers/{workerId}` | DELETE after confirming legacy scope | Existing worker/provider profiles may contain personal data |
| `marriageProfiles/{profileId}` | DELETE all | Personal marriage profiles |
| `matchingDrafts/{draftId}` | DELETE all | Proposed customer matches |
| `confirmedMatches/{matchId}` | DELETE all | Confirmed customer matches and shared details |
| `restaurantPartners/{ownerUid}` | DELETE all legacy records | Retired restaurant partner/customer data |
| `restaurantProducts/{productId}` | DELETE all legacy records | Retired restaurant catalogue data |
| `products/{productId}` | REVIEW before deletion | Generic product path; confirm it contains only retired catalogue data |
| `system/customerCounter` | RESET/delete document | New customer numbering must restart at 1 |

### Preserve — do not delete

- `paymentSettings/current`
- `specialServiceSettings/current`
- `systemSettings/customerScreenVisibility`
- `membershipCardSettings/{settingId}` (configuration only; separately inspect whether customer-linked membership records exist)
- `system/idCounters/sequences/{recordType}` (non-customer operational counters)
- Admin security/configuration documents, Firebase rules, app configuration and updater settings.
- The two approved owner Admin Auth identities.

## Additional data stores that still require source/runtime verification

- Firebase Authentication: enumerate all users, preserve only the two approved Admin identities, and delete all other legacy customer identities. Confirm no other authorized Admin account exists before execution.
- Firestore: inspect every nested subcollection and collection group; rules alone do not prove the full database inventory.
- Firebase Storage: no Storage rules/configuration were found in the inspected `firebase.json`; inspect the actual project bucket and delete only customer-owned legacy objects.
- Customer support chat: the inspected support screen keeps its message transcript in an in-memory list; inspect any account deletion request persistence and any other chat stores before declaring the chat history cleared.
- Complaints: no top-level complaints collection was present in the inspected Firestore rules. Search the deployed database and source for alternate complaint/request paths before execution.
- Device-local data: identify customer-scoped secure-storage/preferences keys. A server reset cannot erase data already cached on customers' phones; a fresh app install or versioned local-data migration may be required.

## Mandatory execution gates

1. Run a read-only inventory and produce counts/paths only; never export customer PII into GitHub logs.
2. Verify service-account project ID equals `swad-ka-jadu` and its permissions are sufficient for Firestore deletion and Firebase Auth user deletion.
3. Confirm the two protected Admin identities exist and can still authenticate; do not print tokens, secrets or private user data.
4. Confirm all nested Firestore subcollections and Storage objects are included in the reviewed manifest.
5. Take a restricted, encrypted backup only if required for rollback/legal obligations; keep it access-controlled and define its expiry. Owner's permanent deletion request must be applied to active production data and any backup lifecycle must be handled separately.
6. Require an explicit destructive execution confirmation. Delete only enumerated customer data and non-admin Auth accounts. Reset the customer counter.
7. Re-run inventory and verify zero legacy customer records/non-admin Auth users remain; verify both Admin identities and protected settings still exist.
8. Record the exact execution time, project, counts and result without logging personal information.

## Current status

**NOT EXECUTED.** The connected GitHub integration can inspect and change repository files but has not provided verified Firebase Admin/Firestore/Auth access. No production customer data or Auth accounts have been deleted. Do not describe the reset as complete until the post-deletion verification gates pass.
