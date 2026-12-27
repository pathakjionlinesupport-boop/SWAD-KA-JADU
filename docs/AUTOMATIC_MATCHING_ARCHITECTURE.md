# Automatic matching — current limit and durable remedy

## Current verified implementation

The Firestore snapshot listeners are created by `AdminHomeScreen` inside the signed-in Admin app. They watch pending special-service, travel and catering bookings, plus approved marriage profiles. The matching work then runs on that Admin device through `GeminiMatchingService`.

Therefore:
- Admin app open, signed in and online: new matching events can be processed.
- Admin app closed, phone off, Android process stopped, or no network: no client listener is active; new matching is delayed.
- When the Admin app reconnects, the initial Firestore snapshots can trigger a re-check, subject to app startup, network, quotas and model availability.
- Intelligent OFF stops automatic matching. The Admin's explicit manual matching buttons remain available.
- A candidate proposal is not a booking confirmation. Admin retains final review, payment decisions and consent checks.

## Durable remedy

Move the event handlers to a trusted server-side Firestore-triggered Cloud Function. The function should:
1. Trigger on creation/status transition of eligible booking/profile documents.
2. Verify status, service/provider eligibility and deduplicate by source record.
3. Use a server-held Gemini credential (never a key embedded in the Android app).
4. Write only a pending proposal; never confirm bookings, verify payments or disclose contacts.
5. Read the Admin-controlled `serviceControls/current.intelligentEnabled` flag and fail closed if it cannot be read.
6. Keep manual Admin buttons as an independent fallback and log failures for Admin review.

## Cost and deployment gate

The project has previously been identified as Firebase Spark. Cloud Functions for Firebase requires the Blaze plan and a linked Cloud Billing account. Firebase currently lists a no-cost monthly allowance of 2 million invocations, 400,000 GB-seconds, 200,000 CPU-seconds and 5 GB internet egress, but deployment/container storage and usage above no-cost allowances can incur charges. This is not a guaranteed zero-cost service. Gemini model/API usage may have separate limits or charges. Do not deploy or link billing without the owner's explicit approval.

References:
- https://firebase.google.com/docs/functions/faq-and-troubleshooting
- https://firebase.google.com/docs/projects/billing/firebase-pricing-plans
