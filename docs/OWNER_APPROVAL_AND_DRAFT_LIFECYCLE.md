# Owner Approval and Draft Lifecycle

## Non-negotiable rule
No AI-generated or manually proposed application change becomes live without explicit owner approval. This rule is immutable from the AI side.

## Proposal record
Each proposal must include:
- unique ID, title, description and originating owner command;
- creator (owner/manual or provider/model/agent);
- target branch and base commit;
- affected paths and complete diff/preview;
- expected behavior and acceptance criteria;
- risk level and rollback plan;
- cost estimate, currency, one-time/recurring status and free/open-source/paid classification;
- license and dependency notes;
- test/analyzer/build results with links and timestamps;
- version number and parent proposal ID;
- status and complete event history.

## States
`DRAFT` → `CHECKING` → `READY_FOR_OWNER` → `APPROVED` → `APPLIED` → `RELEASED`.
Alternative terminal/intermediate states: `REJECTED`, `BLOCKED`, `SUPERSEDED`, `ROLLED_BACK`.

Approval cannot be inferred from a chat message such as "looks good" unless the authenticated owner uses the explicit approval control with a confirmation summary. Approval is scoped to one proposal version and its exact diff. Any subsequent change creates a new version and requires new approval.

## Actions
- Accept: owner-only; binds approval to exact proposal ID, version and diff hash. Run required gates before merge/apply.
- Reject: owner-only; stop the proposal from being applied. Preserve an audit event and proposal metadata.
- Improve: create a child version and preserve the prior proposal for comparison.
- Copy: copy the complete visible AI answer or proposal text, without granting any authority.

## Release and rollback
Content/configuration updates may be activated dynamically only after approval and validation. Flutter/Dart source changes require a new build and distribution/install update; they cannot rewrite an already-installed APK in place. Preserve a known-good release commit and rollback instructions.

## Cost guard
No paid API, subscription, hosting plan, quota upgrade or purchase may be enabled without a separate owner approval. Display estimates and uncertainty before approval. Free availability is not guaranteed permanently.
