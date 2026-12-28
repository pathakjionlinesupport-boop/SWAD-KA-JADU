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

## Gemini CLI context and tool limits
- Never ingest, summarize, or send the entire repository to the model.
- Read this file and the complete owner Issue first. Identify only 3–6 files directly needed for the requested change.
- Read selected files individually. Expand the list only when a concrete dependency requires it, and explain why.
- Use targeted search terms; do not recursively enumerate the repository or read unrelated folders.
- Skip assets, images, generated output, build directories, dependency caches, lockfiles, and .git metadata unless the Issue specifically requires them.
- Keep tool results and quoted source excerpts short; request relevant line ranges where supported.
- Available local workspace tools: list_directory, read_file, glob, grep_search.
- Available GitHub MCP tools: issue_read, get_file_contents, search_code, list_issues, search_issues, list_pull_requests, search_pull_requests, create_branch, create_or_update_file, create_pull_request, add_issue_comment.
- Use only the listed tools. Do not invent tool names or request shell/terminal execution.
- Gemini CLI uses the existing Gemini API key and Free Tier; do not enable Vertex AI, Code Assist, billing, or any paid authentication path.
