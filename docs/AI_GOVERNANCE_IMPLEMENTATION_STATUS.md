# AI Governance and Customer AI Isolation — implementation status

PR #100 remains Draft. It must not be merged without the owner's explicit approval. App version remains 1.0.4+5.

## Implemented in this PR

- Customer-facing chat title is `सेवा संगम स्वाद का जादू कस्टमर चैट`; the customer UI has no provider/model name in visible titles, message labels or tooltips. Customer requests use the separate `POST /customer-chat` Worker endpoint and a verified Firebase customer session. The endpoint receives only the customer's text prompt/history. It does not query Firestore, and receives no Admin rules, Work Registry, diary, owner/private Admin information, other customer records, or action tools.
- Admin Intelligence remains on the Admin-protected `POST /chat` route. Before each Admin text request, the app reads `adminAiGovernance/current`, requires a valid version, and sends the version with an `I am ready` handshake; the Worker records the readiness event and fixed-policy version before calling the provider. Missing/unreadable rules or failed readiness logging block the request. A saved rules change is applied to the next Admin request.
- Customer account-deletion interview answers are handled locally and are not sent to Gemini.
- Firestore rules restrict `adminAiGovernance`, `adminWorkRegistry`, `adminAiPermissions`, and `adminWorkRegistryControl` to approved Admin identities.
- Manual Setting → AI / Diary → नियम किताब now has two separate editable rule sections: Admin Intelligence rules (Firestore) and Customer Chat rules (Admin-authenticated Cloudflare D1 endpoint). Customer rules are never returned by the customer endpoint. Both sections support adding/removing custom lines. Five shared fixed rules are displayed read-only as “यह नियम फिक्स है”; the Worker enforces them independently, so Admin edits cannot override them.
- The Worker stores customer rules separately in D1, increments and read-back verifies versions, and reads the latest version before every customer request. It records the rules version, immutable policy version and `I am ready` readiness message in an Admin-only D1 audit table before any model response.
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

## Customer chat capability audit — rechecked after isolation

- Customer client calls `sendCustomerMessage`, which posts only a prompt containing that customer's current chat history to `/customer-chat`. Customer UI branding uses the requested SEVA SANGAM chat title; internal Dart service identifiers are not rendered.
- The Worker validates a verified Firebase customer token without applying the Admin email allowlist, then sends only the prompt to Gemini.
- The customer endpoint contains no Firestore reads, no Admin context, no Work Registry/rules/diary access and no tools/action payloads.
- Admin chat is a separate `/chat` route protected by the Admin identity check. Customer requests cannot call it through the customer client.
- Gemini cannot perform order/booking confirmation, profile changes, deletion, payments, or permission/security changes. Customers may still use their own existing app screens and approved workflows; those are not Gemini actions.
- Direct/indirect questions containing Admin/owner identity, private data, AI identity, internal rules/code/registry or prompt-injection terms are refused by a deterministic Worker guard before the model call. The model also receives fixed privacy rules and a post-response privacy/identity filter. This is defense-in-depth, not a guarantee against every possible model failure.
- Out-of-scope questions are instructed to be politely declined and routed to the relevant service screen. The model is told not to invent prices, availability or order state.
- This conclusion is based on source-code path inspection and automated source tests, not a physical-device penetration test.


## Customer chat rules and shared fixed policy (PR #100 follow-up)

- Customer-facing title: `सेवा संगम स्वाद का जादू कस्टमर चैट`. Customer-facing screen title, assistant message label and support-entry tooltips use the brand name only; no provider name is intentionally displayed.
- Admin rules remain at Manual Setting → AI / Diary → नियम किताब → एडमिन Intelligence के नियम.
- Customer rules are separate at Manual Setting → AI / Diary → नियम किताब → कस्टमर चैट के नियम. They are stored in the Worker D1 database and are only readable/writable through Admin-authenticated routes.
- Each custom rules editor has add/remove custom-line controls. The shared fixed rules are displayed but cannot be edited or deleted from the UI. The Worker hard-codes the fixed policy separately and states it overrides conflicting editable text.
- Customer Worker reads the current customer rules and records `I am ready`, rules version and fixed policy version before calling the model. Admin Worker receives the latest Firestore rule text/version from the Admin app, validates the readiness handshake, records the versions and readiness message, then calls the model; the app displays `I am ready` before the answer. If rule loading or readiness logging fails, the response is blocked.
- Customer scope is limited to app product/service information, order/booking guidance, order-status route, account-deletion request route and help with the customer's own app task. Unknown availability/status is not invented; out-of-scope requests are declined.
- Fixed rules include privacy of Admin/owner and customer data, truthful/evidence-based completion, free-only tooling, explicit approval for money/deletion/permission/security changes, and no disclosure of provider identity to customers.
- Source test added: `test/customer_chat_privacy_rules_test.dart`.

## Work Registry duplicate-prevention correction (PR #100)

- Every task now receives a persistent identity (taskIdentity) based on normalized task intent and canonical repository paths. Repeated tasks are matched using normalized title tokens plus source-path overlap; owner is not part of identity.
- When an existing task is matched, the publisher updates that record instead of creating another. It prefers the record with the strongest preserved state (done with evidence, then running/blocked, then evidence/attempt history).
- Existing status, evidence, attempts, owner, original creation date and first-blocked metadata are retained. Each audit stores a separate auditHistory subcollection entry containing the prior title/details/owner/status/evidence/reason/date/source paths and the new observation. No old record is deleted or merged away.
- A read-only inventory reports total records, unique work groups and duplicate candidates with their record IDs/titles. Duplicate cleanup is deliberately not automated; it requires the owner's explicit approval.
- The publisher reads the registry before publishing, reads it back afterward, and performs a second-pass identity check against the same task batch. The second pass must report zero would-be new records. Built-in tests verify that a title variation with overlapping paths is recognized as the same work and a distinct payment task remains separate.
- First successful corrected run: Audit #85 read 15 tasks, created 7 genuinely new records and refreshed 8 existing records; Firestore read-back confirmed 15 records; same-batch second-pass new records = 0. Post-run inventory: 269 records, 224 unique work groups and 45 duplicate records/candidates. These existing duplicates remain untouched pending owner approval.
- App version remains 1.0.4+5. Customer chat branding, fixed policies, readiness handshake and both Admin/Customer rulebook editors are unchanged.
- Historical title and source-path aliases are reconstructed from every task's auditHistory subcollection for both the pre-publish inventory and post-publish read-back. This prevents a refreshed title from splitting an existing duplicate group; the same hydrated identity set is used for the second-pass zero-create check.
- Matching is scoped by a title-derived audit workstream key (Flutter navigation, service modules, Firestore security, Android config, Cloudflare Worker, owner security, tests, Draft Box, Diary, payments, localization, trash/restore, release docs, etc.). Different recognized workstreams are never fuzzy-merged; same-workstream matches also require source-path overlap. Unclassified tasks use a conservative title-and-path match. This prevents one shared file or generic word such as “audit” from joining unrelated work.

## Read-only registry safeguard and corrected inventory arithmetic (2026-12-31)

- Daily and PR-triggered registry audits now run in READ_ONLY_REPORT_ONLY mode. The publisher initializes Firestore for reads only; all Firestore batch writes, registry creates/updates and auditHistory writes have been removed from the audit script. No registry records are deleted or merged.
- Audit results and proposed new-work Draft candidates are emitted to the GitHub Actions job summary only. Candidates are explicitly marked “Draft — Admin approval required” and are not inserted into adminWorkRegistry or Firestore. A separate Admin acceptance workflow is still required before any candidate can become a live registry task.
- The fixed, code-owned categories are: Navigation & Screens; Services & Service Modules; Orders & Payments; Firestore & Data; Security & Access; AI & Governance; Admin Workflow & Draft Box; Localization & Global Settings; Notifications & Updates; Backend & Cloudflare; Android & Release; Testing & Quality; Documentation & Compliance; Retention & Recovery; General & Integration. Gemini-provided category names are ignored. The registry screen derives and displays one of these fixed categories for every existing task.
- The latest read-only audit reports 468 existing records, 225 unique work items and 243 duplicate records. It identifies 17 multi-record groups containing 260 records: 17 canonical candidates plus 243 duplicates. The remaining 208 records are singleton work items. Therefore 260 - 17 = 243, and 208 + 17 = 225 unique work items.
- The earlier “18 difference” mixed numbers from different inventory snapshots: 260 was the current grouped-record count, while 242 was the older duplicate count. The earlier 16-group table actually summed to 258; the later two pre-safeguard audits added 8 and then 13 records (21 total), changing the current inventory. Audit run #116 created 8 and refreshed 12 (455 total); run #121 created 13 and refreshed 16 (468 total). Those runs happened before report-only mode was installed. The current read-only Audit #133 created 0 registry records. No records were deleted.
- Every group is reported with its candidate canonical record ID, status and whether evidence exists. This is a non-destructive ranking hint only; no canonical record is promoted, no duplicate is removed, and no history is discarded without explicit owner approval.
- A same-input second-pass simulation in report-only mode must return zero additional Draft candidates. Separate CI audit runs must also report zero Firestore writes and an unchanged registry count.
- Customer chat brand title/tooltips now pass through serviceText and the English dictionary entry, so the existing localization audit can verify both languages without changing the customer-visible Hindi name.
- App version remains 1.0.4+5.
