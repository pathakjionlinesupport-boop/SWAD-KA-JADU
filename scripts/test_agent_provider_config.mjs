import assert from 'node:assert/strict';
import { AGENT_PROVIDERS, AGENT_WORKERS, FALLBACK_PROVIDERS, GEMINI_MANAGER, providerAvailability, isQuotaExhausted } from './agent_provider_config.mjs';

assert.equal(GEMINI_MANAGER.id, 'gemini-manager');
assert.deepEqual(AGENT_WORKERS.map((p) => p.id), [
  'groq','zai-glm-flash','modelscope','nvidia-nim','openrouter',
  'cloudflare-workers-ai','vercel-ai-gateway','pollinations','siliconflow',
]);
assert.deepEqual(FALLBACK_PROVIDERS.map((p) => p.id), ['cohere','runner-local-oss']);
assert.equal(AGENT_PROVIDERS.length, 11);
const empty = providerAvailability({});
assert.equal(empty.length, 11);
assert.ok(empty.filter((p) => p.id !== 'runner-local-oss').every((p) => p.status === 'waiting-for-secret'));
assert.equal(empty.at(-1).status, 'waiting-for-secret');
const ready = providerAvailability({
  GROQ_API_KEY:'x', ZAI_API_KEY:'x', MODELSCOPE_API_KEY:'x', NVIDIA_API_KEY:'x',
  OPENROUTER_API_KEY:'x', CLOUDFLARE_API_TOKEN:'x', CLOUDFLARE_ACCOUNT_ID:'account',
  VERCEL_AI_GATEWAY_API_KEY:'x', POLLINATIONS_API_KEY:'x', SILICONFLOW_API_KEY:'x',
  COHERE_API_KEY:'x', RUNNER_LOCAL_MODEL_ENABLED:'true',
});
assert.ok(ready.every((p) => p.status === 'configured-unverified'));
assert.deepEqual(providerAvailability({ CLOUDFLARE_API_TOKEN: 'x' })[5].missing, ['CLOUDFLARE_ACCOUNT_ID']);
assert.equal(isQuotaExhausted(429), true);
assert.equal(isQuotaExhausted(403, 'RESOURCE_EXHAUSTED: quota'), true);
assert.equal(isQuotaExhausted(401, 'invalid key'), false);
assert.equal(isQuotaExhausted(402, 'payment required'), false);
console.log('PASS: Gemini manager separate; nine workers, Cohere and Runner-local fallback ordered; missing keys and quota classification verified.');
