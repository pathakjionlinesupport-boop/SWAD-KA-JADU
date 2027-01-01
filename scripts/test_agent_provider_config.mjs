import assert from 'node:assert/strict';
import { AGENT_PROVIDERS, providerAvailability, isQuotaExhausted } from './agent_provider_config.mjs';

assert.deepEqual(AGENT_PROVIDERS.map((p) => p.id), [
  'google-gemini', 'groq', 'openrouter', 'cloudflare-workers-ai',
]);
const empty = providerAvailability({});
assert.equal(empty.length, 4);
assert.ok(empty.every((p) => p.status === 'waiting-for-secret'));
const ready = providerAvailability({
  GEMINI_API_KEY: 'x', GROQ_API_KEY: 'x', OPENROUTER_API_KEY: 'x',
  CLOUDFLARE_API_TOKEN: 'x', CLOUDFLARE_ACCOUNT_ID: 'account',
});
assert.ok(ready.every((p) => p.status === 'configured-unverified'));
assert.deepEqual(providerAvailability({ CLOUDFLARE_API_TOKEN: 'x' })[3].missing, ['CLOUDFLARE_ACCOUNT_ID']);
assert.equal(isQuotaExhausted(429), true);
assert.equal(isQuotaExhausted(403, 'RESOURCE_EXHAUSTED: quota'), true);
assert.equal(isQuotaExhausted(401, 'invalid key'), false);
assert.equal(isQuotaExhausted(402, 'payment required'), false);
console.log('Agent provider order, missing-secret waiting state, and quota classification passed.');
