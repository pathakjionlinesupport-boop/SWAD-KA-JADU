# SWAD KA JADU — Smart Admin Panel Specification

Status: Approved design baseline; implementation not yet connected to a live AI service.
Last updated: 2026-12-14.

## Product goal
A private owner-only control center inside the existing Flutter app. Customers must not see an Admin button or discover admin content through ordinary navigation. The initial proposed entry gesture is a long-press on the SWAD KA JADU brand mark in the home header. This gesture is only an entry route, never an authentication or security boundary.

## Owner and AI authority
- The human owner is the sole final authority.
- AI models are assistants and may inspect, analyze, recommend, and prepare drafts.
- No AI may publish, merge, release, or activate a change without explicit owner approval.
- Owner approval is permanently enabled. No model, agent, fallback, or configuration may disable or bypass it.
- Paid services, subscriptions, usage upgrades, and paid API plans require separate explicit owner approval.

## Admin areas
1. **AI Chat Center** — conversational assistant, model selector, complete-response copy action, conversation history.
2. **Draft Manager** — multiple pending drafts, previews, file list/diff, impact, estimated cost, free/paid/open-source classification, tests, version history, Accept / Reject / Improve actions.
3. **Manual Control Center** — owner-operated editing and configuration using the same draft and approval pipeline as AI proposals.
4. **AI Model Manager** — provider/model registry, capability metadata, availability, default selection, API connection status, cost limits, disable/replace controls.
5. **Activity & Handover Center** — work journal, checkpoints, task status, model handover reports, verification evidence, audit history.
6. **Application Health** — latest build, test results, known failures, rollback target and release state.

## Conversation and draft trigger
Ordinary messages remain conversation and must not modify the app. A command ending with the exact trigger token `271903` may request a draft. The token is a workflow trigger only; it is NOT a password, owner identity proof, or security credential. The server must independently authenticate the owner and authorize the request. Remove the trigger token from the stored command body after parsing, while retaining a safe audit event that a draft command was invoked.

## Draft lifecycle
- AI/manual editor creates a versioned proposal in an isolated draft/branch.
- A draft records purpose, user request, proposed changes, affected files, before/after diff, risks, cost estimate and cost category, dependencies, tests, build status, author/model, timestamps and parent version.
- **Accept**: requires owner authentication and explicit confirmation; run required checks; only then merge/apply. A code change still needs a new app build and distribution/update before installed APKs change.
- **Reject**: close/cancel the proposal and prevent application. Preserve a minimal audit record; do not silently erase history.
- **Improve**: create a new version linked to the previous version. Never overwrite the prior version.
- Multiple drafts may remain pending independently.
- Manual changes use the same review, test, approval and rollback path.

## Safety and recovery
- Work on a branch or isolated workspace, not directly on the live release branch.
- Never delete or rename existing files without checking references and obtaining owner approval.
- Run formatter, static analysis, tests and release build before an accepted code change is released.
- Save known-good commit identifiers and provide rollback.
- Block acceptance when required checks fail or required evidence is missing.
- Show uncertainty honestly; do not fabricate test, cost, license or model availability claims.

## Technology independence
Use provider adapters and an internal AI Router. Keep app business logic independent of any one model vendor. Store portable project records and exportable JSON/Markdown. Keep provider credentials outside the mobile app. Prefer free/open-source and self-hostable components, but disclose that free tiers, licenses, quotas and hosting availability can change.

## Initial default
Provider label: Gemini.
Requested model ID: `gemini-3.5-flash-lite`.
This is a requested default identifier, not proof that the model is currently available to the connected API. Validate it against the provider's live model list when backend integration is configured. Do not silently substitute another model.
