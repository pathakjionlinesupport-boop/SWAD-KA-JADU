# AI Provider Architecture

## Current state
- Gemini remains the existing/default provider. Its current chat and draft workflows are not changed by the reserved OpenAI slot.
- OpenAI is reserved in the provider registry but disabled.
- No OpenAI API key, endpoint, model call, or paid usage is configured.
- The Android app must never contain an OpenAI secret.

## Future activation requirements
1. Deploy a trusted HTTPS backend/gateway. The backend stores the OpenAI API key as a server-side secret.
2. Authenticate the app owner through Firebase Authentication and verify the identity/authorization on the backend.
3. Add server-side usage limits, request logging without secrets, timeout handling, and a hard spending limit.
4. Route only owner-manager prompts to OpenAI. Keep customer support and customer data isolated.
5. Return proposals/drafts only. Do not allow model output to directly mutate app data, code, payments, or settings.
6. Preserve the existing explicit owner ACCEPT workflow for every proposed app change.
7. Test the gateway, authorization failures, quota exhaustion, and Gemini fallback before enabling the provider.

## Security rule
Never put an OpenAI API key in Flutter source, APK assets, Remote Config, Firestore readable by clients, or Android Secure Storage. The app should call an authenticated server; only that server should call OpenAI.
