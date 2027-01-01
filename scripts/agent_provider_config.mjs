// Ordered Free-tier provider inventory. Keys are read only from environment variables.
export const AGENT_PROVIDERS = Object.freeze([
  { id: 'google-gemini', order: 1, label: 'Google Gemini API', keyEnv: 'GEMINI_API_KEY', accountEnv: null },
  { id: 'groq', order: 2, label: 'Groq', keyEnv: 'GROQ_API_KEY', accountEnv: null },
  { id: 'openrouter', order: 3, label: 'OpenRouter', keyEnv: 'OPENROUTER_API_KEY', accountEnv: null },
  { id: 'cloudflare-workers-ai', order: 4, label: 'Cloudflare Workers AI', keyEnv: 'CLOUDFLARE_API_TOKEN', accountEnv: 'CLOUDFLARE_ACCOUNT_ID' },
]);

export function providerAvailability(env = process.env) {
  return AGENT_PROVIDERS.map((provider) => {
    const hasKey = Boolean(String(env[provider.keyEnv] || '').trim());
    const hasAccount = !provider.accountEnv || Boolean(String(env[provider.accountEnv] || '').trim());
    return Object.freeze({
      id: provider.id,
      order: provider.order,
      label: provider.label,
      status: hasKey && hasAccount ? 'configured-unverified' : 'waiting-for-secret',
      missing: [
        ...(!hasKey ? [provider.keyEnv] : []),
        ...(!hasAccount ? [provider.accountEnv] : []),
      ],
    });
  });
}

// HTTP quota exhaustion is the only automatic failover signal.
// Auth, billing, model and policy errors stop safely instead of silently skipping.
export function isQuotaExhausted(status, responseText = '') {
  if (status === 429) return true;
  return status === 403 && /quota|rate.?limit|resource.?exhausted/i.test(responseText);
}
