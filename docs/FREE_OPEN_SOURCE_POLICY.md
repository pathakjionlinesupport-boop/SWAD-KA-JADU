# Permanent Free and Open-Source Technology Policy

Status: OWNER-MANDATED, PERMANENT PROJECT POLICY.
Applies to every current and future app feature, AI provider, model, plugin, SDK, tool, hosting service and workflow.

## Non-negotiable rules
1. Do not add paid subscriptions, paid plugins, paid SDKs, paid model endpoints, paid hosting, paid automation services or tools that require a recurring fee.
2. Prefer OSI-approved open-source software with a permissive license (MIT, Apache-2.0, BSD) and a model whose own weights/license permit the intended use.
3. Prefer offline/on-device and self-hostable options so core app functions do not depend on a vendor server.
4. No trial-only, freemium lock-in, mandatory credit card, usage-based billing, or hidden paid dependency.
5. Do not enable billing or route requests to paid quotas. Existing Gemini may remain only while the configured usage is genuinely zero-cost; if free quota is unavailable/exhausted or billing is required, stop and notify the owner rather than incur charges.
6. Before adding any dependency/model/tool, record source, exact version, software license, model/weight license, data/network behavior, device requirements, and any non-zero cost. Reject it if any required item is unknown or incompatible.
7. A free API tier is not open source. Label cloud services honestly and keep offline open-source options as the preferred long-term route.
8. Never download or bundle model weights automatically without checking size, checksum, license and device storage. Do not bundle large weights into the APK by default.
9. No new paid dependency is permitted in pubspec.yaml, Gradle, native Android, backend or CI.
10. If a task cannot be done with free/open-source tools, mark it BLOCKED and explain; never silently introduce a paid substitute.

## Approved initial evaluation catalogue
- llama.cpp — MIT runtime for local GGUF inference; Android integration and device benchmarking still required.
- Qwen2.5-0.5B-Instruct — Apache-2.0 model license; offline compatibility and device performance must be tested.
- Qwen2.5-1.5B-Instruct — Apache-2.0 model license; offline compatibility and device performance must be tested.
- whisper.cpp — MIT offline speech-to-text runtime; model license and Hindi accuracy must be checked per model.
- Vosk — Apache-2.0 speech recognition toolkit; Hindi model availability/quality and packaging must be checked.
These are a research shortlist only, not installed or active features. Keep each model's own license separate from the runtime's license.

## Existing Gemini exception
Gemini is the current working integration. It is not open source. Keep it only as a transitional provider while it can be used without payment. Never silently switch it to a paid tier. Prefer replacing routine workloads with a verified offline model as device capability permits.

## Owner approval
The owner must approve only exceptional cases that change security, privacy, data sharing, irreversible actions or create unavoidable costs. No paid service can be approved as a normal project dependency under this policy; revise this policy only if the owner explicitly changes it.

## UI truthfulness
A dropdown/catalog entry means only "listed for future evaluation". It must not be presented as connected, installed, downloaded, selectable for live inference, or ready until integration and device tests actually pass.
