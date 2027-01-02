// Gemini is the manager. These nine services are workers; Cohere and the
// Runner-local model are fallback tiers. Secrets are read only from env.
export const GEMINI_MANAGER = Object.freeze({ id: 'gemini-manager', label: 'Gemini Manager', keyEnv: 'GEMINI_API_KEY' });

export const AGENT_WORKERS = Object.freeze([
  { id: 'groq', order: 1, label: 'Groq', keyEnv: 'GROQ_API_KEY' },
  { id: 'zai-glm-flash', order: 2, label: 'Z.ai GLM Flash', keyEnv: 'ZAI_API_KEY' },
  { id: 'modelscope', order: 3, label: 'ModelScope', keyEnv: 'MODELSCOPE_API_KEY' },
  { id: 'nvidia-nim', order: 4, label: 'NVIDIA NIM', keyEnv: 'NVIDIA_API_KEY' },
  { id: 'openrouter', order: 5, label: 'OpenRouter', keyEnv: 'OPENROUTER_API_KEY' },
  { id: 'cloudflare-workers-ai', order: 6, label: 'Cloudflare Workers AI', keyEnv: 'CLOUDFLARE_API_TOKEN', accountEnv: 'CLOUDFLARE_ACCOUNT_ID' },
  { id: 'vercel-ai-gateway', order: 7, label: 'Vercel AI Gateway', keyEnv: 'VERCEL_AI_GATEWAY_API_KEY' },
  { id: 'pollinations', order: 8, label: 'Pollinations', keyEnv: 'POLLINATIONS_API_KEY' },
  { id: 'siliconflow', order: 9, label: 'SiliconFlow', keyEnv: 'SILICONFLOW_API_KEY' },
]);

export const FALLBACK_PROVIDERS = Object.freeze([
  { id: 'cohere', order: 10, label: 'Cohere last resort', keyEnv: 'COHERE_API_KEY' },
  { id: 'runner-local-oss', order: 11, label: 'Runner local open-source model', keyEnv: null },
]);

export const AGENT_PROVIDERS = Object.freeze([...AGENT_WORKERS, ...FALLBACK_PROVIDERS]);

export function providerAvailability(env = process.env) {
  return AGENT_PROVIDERS.map((provider) => {
    const hasKey = provider.keyEnv === null || Boolean(String(env[provider.keyEnv] || '').trim());
    const hasAccount = !provider.accountEnv || Boolean(String(env[provider.accountEnv] || '').trim());
    const localReady = provider.id !== 'runner-local-oss' || String(env.RUNNER_LOCAL_MODEL_ENABLED || '') === 'true';
    return Object.freeze({
      id: provider.id,
      order: provider.order,
      label: provider.label,
      status: hasKey && hasAccount && localReady ? 'configured-unverified' : 'waiting-for-secret',
      missing: [
        ...(provider.keyEnv && !hasKey ? [provider.keyEnv] : []),
        ...(!hasAccount ? [provider.accountEnv] : []),
        ...(!localReady ? ['RUNNER_LOCAL_MODEL_ENABLED'] : []),
      ],
    });
  });
}

// Only explicit quota/rate-limit responses advance a worker automatically.
export function isQuotaExhausted(status, responseText = '') {
  return status === 429 || (status === 403 && /quota|rate.?limit|resource.?exhausted/i.test(responseText));
}
