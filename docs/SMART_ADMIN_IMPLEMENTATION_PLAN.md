# Smart Admin Panel — Implementation Plan

This plan is staged to keep the existing customer app working.

## Existing verified baseline (2026-12-14)
- Flutter app uses a small, dependency-light structure.
- Existing customer screens: home and category.
- Existing shared theme and home widgets are in place.
- Current GitHub Actions pipeline runs Flutter dependency install, analyze, widget tests and release APK build.
- Last verified successful baseline: commit `9997e2f1b87d33f5468da5e6d48946e5e27551f6`, Build APK run #100, run ID `49338438101`.
- Existing app has no live Admin UI, AI backend, model connection, draft persistence or owner authentication yet.

## Stage 1 — Foundation (this commit)
- Add permanent Smart Admin, owner-approval, provider-independence and handover specifications.
- Add a small provider-default configuration constant with the requested Gemini model identifier.
- Keep current app behavior unchanged.
- Do not add a paid dependency or expose an Admin button.

## Stage 2 — Admin UI shell
- Add hidden entry gesture from the existing brand mark, followed by real owner authentication (gesture is not security).
- Add responsive Hindi-first Admin shell and sections: Chat, Drafts, Manual Controls, Models, Activity/Handover, Health.
- Implement copy actions and UI state for draft status; do not pretend AI requests work until backend exists.
- Add tests for hidden entry, customer visibility and owner-only navigation.

## Stage 3 — Backend and AI gateway
- Choose a deployable, replaceable backend only after cost, license, hosting and owner-control review.
- Implement server-side secrets, owner authentication, provider adapters, AI Router and Gemini connection.
- Verify the exact model identifier against live provider metadata before first request.
- Implement chat-only mode separately from draft-trigger mode.
- Treat `271903` as a draft workflow trigger, never as authentication.

## Stage 4 — Draft engine and approval
- Store versioned drafts, diffs, tests, cost estimates and audit events.
- Implement Accept / Reject / Improve as real owner-authorized actions.
- Enforce approval on the server and repository write path, not just in the UI.
- Run tests and build before applying approved code changes.

## Stage 5 — Handover and multi-agent readiness
- Implement onboarding manifest, repository coverage scanner, task journal and checkpoint store.
- Gate `I'M READY` on machine-verifiable evidence.
- Add agent role/capability registry and failover only after the single-model flow is reliable.

## Stage 6 — Release and recovery
- Maintain known-good commit/release records.
- Provide rollback and recovery drills.
- Document APK distribution and app-update requirements.

## Completion criteria
The Admin Panel is not "complete" until the hidden entry, owner authentication, chat backend, real draft persistence, approval enforcement, test/build gates, handover verification and rollback have all been implemented and tested. Documentation and a model-name constant alone are foundation work, not a working AI Admin Panel.
