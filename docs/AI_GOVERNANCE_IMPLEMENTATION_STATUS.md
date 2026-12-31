# AI Governance and Customer AI Isolation — implementation status

PR #100 remains Draft. It must not be merged without the owner's explicit approval. App version remains 1.0.4+5.

## Implemented in this PR

- Customer Gemini uses the separate `POST /customer-chat` Worker endpoint and a verified Firebase customer session. The endpoint receives only the customer's text prompt/history. It does not query Firestore, and receives no Admin rules, Work Registry, diary, owner/private Admin information, other customer records, or action tools.
- Admin Gemini remains on the Admin-protected `POST /chat` route. Before each Admin text request, the app reads `adminAiGovernance/current`; missing or unreadable rules block the request. A saved rules change is therefore applied to the next Admin Gemini request.
- Customer account-deletion interview answers are handled locally and are not sent to Gemini.
- Firestore rules restrict `adminAiGovernance`, `adminWorkRegistry`, `adminAiPermissions`, and `adminWorkRegistryControl` to approved Admin identities.
- Manual Setting → AI / Diary includes the Admin rules editor, live Work Registry, and permission request/approval screen.
- Daily audit workflow uses GitHub Actions and the free Gemini API key. The first successful Admin Gemini scan generated 15 tasks and the publisher confirmed a Firestore read-back of 15 documents: Gemini 10, रजिया 2, Admin 3.
- The audit prompt covers Flutter screens/routes/buttons, services/models, Firestore rules/indexes, Cloudflare Worker, Android config, workflows/tests/docs and the seven service modules. This is an initial repository-wide audit pass; it does not claim every runtime path or phone interaction has been exhaustively tested.
- Publisher validates source paths, uses stable task IDs/title matching, preserves running/blocked/done-with-evidence status, existing owner reassignment, attempts and evidence, and verifies the Firestore write by reading back today's audit records.
- Work Registry displays Pending/running/done/blocked, owner counts, task IDs, blocked age, reasons and recent attempts. Done without evidence is displayed as Pending.
- The sequential controller uses an Admin-only Firestore lock and prevents starting another task while one is running. A task can be marked done only after evidence is submitted.
- Repeated identical block reasons increment a counter and reassign responsibility from Gemini to रजिया, then to Admin. The first blocked date and latest attempts are retained.
- Permission screen records permission, purpose, risk, safer alternative, task ID, decision, approving Admin UID and timestamp. Tasks marked permission-required cannot start until a matching permission is approved.
- Gemini quota/response failure falls back to a free local repository inventory. That fallback creates Pending coverage tasks and clearly labels them as local fallback, not Gemini findings or verified defects. No second free AI provider is configured.
- Workflow is restricted to the repository owner actor. The schedule is 02:30 UTC (08:00 IST) daily. GitHub scheduled workflows run from the default branch, so automatic daily scheduling becomes active only after this Draft PR is merged. While the PR remains Draft, owner PR updates can trigger the audit workflow.
- No new service, paid tool, billing activation, payment change, or deletion of existing app features/services was introduced. Membership card and update/notification systems were not intentionally changed.

## Verification still pending

1. Firestore Emulator/security-rule tests and Flutter analysis/build must be reviewed from the current PR head. Build number is tracked separately; do not infer success from a run starting.
2. Physical-phone UI testing for the new registry, controller, rules editor and permission screen remains Admin-owned.
3. The first Firestore publication is verified (15 documents read back). Daily schedule execution on the default branch remains pending until merge.
4. The local fallback is a deterministic free inventory scanner, not an alternative AI model. If a second free AI provider is later required, its availability/limits must be verified before configuring it.
5. The Work Registry task list is an initial audit roadmap. Each task remains Pending until a human/agent executes it and records evidence.

## Customer Gemini capability audit — rechecked after isolation

- Customer client calls `sendCustomerMessage`, which posts only a prompt containing that customer's current chat history to `/customer-chat`.
- The Worker validates a verified Firebase customer token without applying the Admin email allowlist, then sends only the prompt to Gemini.
- The customer endpoint contains no Firestore reads, no Admin context, no Work Registry/rules/diary access and no tools/action payloads.
- Admin chat is a separate `/chat` route protected by the Admin identity check. Customer requests cannot call it through the customer client.
- Gemini cannot perform order/booking confirmation, profile changes, deletion, payments, or permission/security changes. Customers may still use their own existing app screens and approved workflows; those are not Gemini actions.
- This conclusion is based on source-code path inspection, not a physical-device penetration test.
