# AI Governance and Customer AI Isolation — implementation status

This PR is a first security/governance increment. It must not be represented as the complete automated repository auditor.

## Implemented in this PR
- A separate `POST /customer-chat` Worker endpoint accepts a verified Firebase customer session. It does not call Admin routes, does not query Firestore, does not receive Admin diary/registry/rules, and exposes no tools or action payloads.
- Admin chat remains on `POST /chat`, protected by the existing owner/Admin email verification.
- The customer client uses only the separate customer endpoint. Customer account-deletion interview answers are handled locally and are not sent to Gemini.
- Admin-owned rules, work-registry, and permission collections are restricted to approved Admin identities in Firestore Rules. Customer clients cannot read or write them.
- Manual Setting gains the Admin-only rules editor. Admin AI text requests fetch the latest rules document each time; missing/unreadable rules block the Admin AI request.
- Work Registry UI reads the live Admin-only Firestore collection rather than showing the previous hard-coded 21-item roadmap. A task marked done without evidence is displayed as Pending.
- App version raised from 1.0.3+4 to 1.0.4+5.

## Not yet implemented; must remain Pending
1. Repository-wide audit runner that reads every Dart screen/route/button, service, Admin screen, Manual Setting and Firestore collection/rule, and produces the initial registry.
2. Daily automatic audit/refresh and durable audit execution history.
3. Registry task generation/upsert, exact attempt/reason recurrence handling, owner reassignment, date aging, and evidence verification workflow.
4. Admin permission-request UI and explicit owner approval workflow with audit timestamps.
5. Sequential one-task-at-a-time execution controller.
6. Free-provider quota detection/fallback with lossless data migration.
7. Phone UI testing remains an Admin-owned task; repository source inspection is not proof of taps on a physical device.

## Customer Gemini capability audit from source
Before this change, customer support called the same `GeminiApiService.sendCustomerMessage` method as Admin chat, which routed to `/chat`. The Worker guarded `/chat` with the verified Admin email check. The app client itself required a verified Firebase session, but the Worker denied ordinary customers. The request contained the user's chat prompt/history only; no Firestore records, Admin diary, owner profile, other customer profile, order tools, booking tools, delete tools, payment tools, or permission tools were supplied to Gemini.
After this change, customer chat goes to `/customer-chat`, which validates a verified Firebase account but provides only text generation with a restrictive customer-support system instruction. It cannot execute orders/bookings, edit profile data, delete data, handle money, or change permissions. The app's separate customer screens still allow customers to perform their own supported UI actions under existing app logic and Firestore rules; those are not actions performed by Gemini.
