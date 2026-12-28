# Firestore Rules — Match Path Audit

Audited file: `firestore.rules` on the launch-readiness branch (28 December 2026).

## Counting method

Count only executable Firestore rule declarations matching the line form `match <path> {`. Comments that merely mention a collection are not rules and are excluded. The top-level `match /databases/{database}/documents` is counted separately from collection/document paths.

- Total executable `match` blocks: **28**
- Root database/document scope: **1**
- Collection/document path declarations inside that scope: **27**
- Unique path expressions: **28** (including the root)
- Repeated path expressions: **0**
- Duplicate collection/document path expressions: **0**

The file contains repeated explanatory comments near the end. Those comments do not declare match blocks and therefore do not increase the path count.

## Executable declarations

| Line | Match path |
|---:|---|
| 4 | `/databases/{database}/documents` (root scope) |
| 30 | `/system/customerCounter` |
| 52 | `/system/idCounters/sequences/{recordType}` |
| 78 | `/serviceControls/current` |
| 101 | `/foodCityControls/{cityId}` |
| 114 | `/restaurantPartners/{ownerUid}` |
| 151 | `/restaurantProducts/{productId}` |
| 216 | `/products/{productId}` |
| 259 | `/categorySettings/current` |
| 271 | `/publishedPosters/current` |
| 285 | `/paymentSettings/current` |
| 311 | `/orders/{orderId}` |
| 368 | `/paymentProof/{proofId}` |
| 386 | `/customers/{uid}` |
| 453 | `/cateringBookings/{bookingId}` |
| 535 | `/haridwarTravelBookings/{bookingId}` |
| 632 | `/specialServiceBookings/{bookingId}` |
| 744 | `/serviceProviders/{providerId}` |
| 780 | `/serviceWorkers/{workerId}` |
| 827 | `/marriageProfiles/{profileId}` |
| 871 | `/specialServiceSettings/current` |
| 889 | `/systemSettings/customerScreenVisibility` |
| 903 | `/membershipCards/{uid}` |
| 926 | `/membershipCardSettings/{settingId}` |
| 943 | `/matchingDrafts/{draftId}` |
| 965 | `/confirmedMatches/{matchId}` |
| 997 | `/contactSettings/current` |
| 1025 | `/serviceMatchProposals/{proposalId}`

Line numbers are based on the exact rules file in this branch; they may move if later edits are made.

## Why the earlier “9 paths × 4” claim is not the current source count

A search for collection-name text can count comments, documentation and references as if they were declarations. This audit counts actual `match` statements only. The current file has no duplicate executable match path. The 9-by-4 statement is therefore not supported by the current source file.

## Reject permission change

Only the `serviceMatchProposals` block changed in this task: its `allow delete` is now `isApprovedAdmin()`. The Admin identity predicate is unchanged. No other collection permission was broadened. `matchingDrafts` retains its existing Admin-only delete permission. Membership card rules were not edited.
