# Gemini Free Tier API instructions

The Issue Agent uses the Gemini Generative Language API directly from GitHub Actions.

- Do not use Gemini CLI, MCP, repository indexing, extensions, or agent tool loops.
- Send only the bounded Issue title, Issue body, and triggering comment; cap each field before sending.
- Request one JSON object containing one plain-text line for docs/GEMINI_TEST.md.
- Only docs/GEMINI_TEST.md may be created or changed by this test workflow.
- GitHub Actions, not Gemini, creates the branch, commit, and pull request.
- Keep the existing single retry after 60 seconds for an HTTP 429 response.
- Use the existing Gemini API key and Free Tier only. Never enable billing, Vertex AI, Code Assist, or paid services.
- Never change app code, membership cards, payments, login, Firebase, or unrelated services.
