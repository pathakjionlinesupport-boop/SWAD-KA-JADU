# AI Provider Independence and Model Routing

## Architecture rule

The permanent owner-mandated policy is in `docs/FREE_OPEN_SOURCE_POLICY.md`. Paid subscriptions, paid APIs, paid plugins, paid SDKs and mandatory paid tools are prohibited. Prefer permissive open-source licenses and offline/self-hosted execution. Existing Gemini may remain only while genuinely zero-cost; never enable billing or paid quota.
The app must not depend on one AI company, model, API, database, hosting company or proprietary workflow. Business rules and draft/approval logic belong to our own application layer, not inside a provider-specific prompt or SDK.

## Provider adapter contract
Every provider adapter should expose a common internal contract for:
- provider/model identity and metadata;
- supported capabilities (chat, code, vision, tool use, long context, structured output);
- request/response normalization;
- streaming support when available;
- token/usage and cost metadata when available;
- timeout, retry, rate-limit and error normalization;
- health/availability checks;
- cancellation and safe fallback.

Do not assume every model supports every capability. The AI Router selects only models whose declared and verified capabilities match the task.

## Model registry
Store provider ID, model ID, display name, enabled state, capability list, context/limits if verified, endpoint type, cost classification, last health check and configuration version. Never store API secrets in the registry or Flutter assets.

## Initial requested default
- Provider: Gemini
- Model ID requested by owner: `gemini-3.5-flash-lite`
- State: selected as desired default; live availability and exact API model identifier must be verified during connection.
- Do not silently switch models if unavailable. Tell the owner and request or use an explicitly approved fallback policy.

## Credentials and deployment
- Never embed provider API keys, service-account files or privileged tokens in the Android APK, Dart source, Git history or public repository.
- Provider calls requiring secrets must go through a controlled server-side gateway or an owner-operated local gateway.
- Keep secrets in environment/secret storage outside Git. Use least privilege, rotation and revocation.
- The gateway must enforce owner identity, quotas, allowed tools, draft-only writes and approval checks.

## Portability
- Prefer open protocols, documented REST/JSON contracts and exportable JSON/Markdown records.
- Keep provider-specific code isolated under adapters.
- Keep conversation, draft, audit and task records in a documented schema with export/import.
- Support provider replacement without changing feature/business logic.
- Prefer free/open-source/self-hostable solutions. Verify the runtime license and model-weight license separately. No paid service or subscription may be added. A free cloud tier is not open source and may be used only while genuinely zero-cost; if that condition ends, stop rather than incur charges.
