# Gemini CLI coding instructions

This repository contains the SEVA SANGAM Android application (Flutter).

## Required workflow
- All requested code changes must be made on a new branch and submitted as a Pull Request targeting `main`.
- Never push directly to `main`, merge a Pull Request, or close an Issue.
- The existing `.github/workflows/build.yml` is the Android build source of truth. Preserve it unless the owner explicitly asks to change it.
- A Pull Request targeting `main` should automatically trigger the existing Android Build APK workflow. Report actual check results; never assume success.

## Preserve existing product behavior
- Keep the Firebase project ID, Android package/applicationId, signing configuration, and update/release mechanism compatible.
- Preserve login/session persistence, hidden Admin entry and security, payment settings, existing Draft Box, customer settings, and existing service routes.
- Do not delete existing screens, features, services, Firebase collections, customer data, or security rules as part of ordinary feature work.
- The planned production customer-data reset is a separate, explicitly controlled operation. Never execute it from a coding Issue.
- Keep the product India-only and maintain privacy and least-privilege access.

## Engineering expectations
- Read the relevant architecture and existing implementation before editing.
- Make small, targeted changes. Avoid unrelated refactors and generated build artifacts.
- Add or update tests for behavior changes when practical.
- Review every changed file before creating a PR.
- Describe limitations and failed checks honestly. Never expose secrets, tokens, credentials, or private customer data.
