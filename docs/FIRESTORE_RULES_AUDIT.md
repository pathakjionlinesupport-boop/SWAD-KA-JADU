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
| 25 | `/system/customerCounter` |
| 41 | `/system/idCounters/sequences/{recordType}` |
| 66 | `/serviceControls/current` |
| 88 | `/foodCityControls/{cityId}` |
| 100 | `/restaurantPartners/{ownerUid}` |
| 137 | `/restaurantProducts/{productId}` |
| 183 | `/products/{productId}` |
| 225 | `/categorySettings/current` |
| 236 | `/publishedPosters/current` |
| 250 | `/paymentSettings/current` |
| 275 | `/orders/{orderId}` |
| 334 | `/paymentProof/{proofId}` |
| 356 | `/customers/{customerId}` |
| 390 | `/cateringBookings/{bookingId}` |
| 450 | `/haridwarTravelBookings/{bookingId}` |
| 510 | `/specialServiceBookings/{bookingId}` |
| 570 | `/serviceProviders/{providerId}` |
| 626 | `/serviceWorkers/{workerId}` |
| 669 | `/marriageProfiles/{profileId}` |
| 713 | `/specialServiceSettings/current` |
| 728 | `/systemSettings/customerScreenVisibility` |
| 741 | `/membershipCards/{uid}` |
| 760 | `/membershipCardSettings/{settingId}` |
| 774 | `/matchingDrafts/{draftId}` |
| 797 | `/confirmedMatches/{matchId}` |
| 828 | `/contactSettings/current` |
| 852 | `/serviceMatchProposals/{proposalId}` |

Line numbers are based on the exact rules file in this branch; they may move if later edits are made.

## Why the earlier “9 paths × 4” claim is not the current source count

A search for collection-name text can count comments, documentation and references as if they were declarations. This audit counts actual `match` statements only. The current file has no duplicate executable match path. The 9-by-4 statement is therefore not supported by the current source file.

## Reject permission change

Only the `serviceMatchProposals` block changed in this task: its `allow delete` is now `isApprovedAdmin()`. The Admin identity predicate is unchanged. No other collection permission was broadened. `matchingDrafts` retains its existing Admin-only delete permission. Membership card rules were not edited.
