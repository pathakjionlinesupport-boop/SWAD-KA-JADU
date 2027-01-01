import assert from 'node:assert/strict';
import { PROVIDER_ORDER, providerRequest, runAgentFailover } from './agent_provider_runtime.mjs';

assert.deepEqual(PROVIDER_ORDER.map((p) => p.id), ['google-gemini', 'groq', 'openrouter', 'cloudflare-workers-ai']);
assert.equal(providerRequest(PROVIDER_ORDER[0], 'hello', {}), null);

const env = {
  GEMINI_API_KEY: 'test-gemini', GROQ_API_KEY: 'test-groq',
  OPENROUTER_API_KEY: 'test-openrouter', CLOUDFLARE_API_TOKEN: 'test-cf',
  CLOUDFLARE_ACCOUNT_ID: 'test-account',
};
const checkpoints = [];
let calls = [];
const result = await runAgentFailover({
  input: 'safe test prompt', env,
  fetchImpl: async (url) => {
    calls.push(url);
    if (url.includes('generativelanguage')) return new Response('quota exceeded', { status: 429 });
    if (url.includes('groq.com')) return new Response('rate limit', { status: 429 });
    return new Response(JSON.stringify({ choices: [{ message: { content: 'done' } }] }), { status: 200 });
  },
  saveCheckpoint: async (value) => checkpoints.push(value),
});
assert.equal(result.status, 'completed');
assert.equal(result.provider, 'openrouter');
assert.equal(calls.length, 3);
assert.equal(checkpoints[0].nextProviderIndex, 1);
assert.equal(checkpoints[1].nextProviderIndex, 2);
assert.equal(checkpoints.at(-1).history.at(-1).status, 'completed');
assert.equal(checkpoints.at(-1).resultSummary, 'done');
assert.equal(checkpoints.at(-1).status, 'waiting-for-admin');
assert.equal(checkpoints.at(-1).nextProviderIndex, PROVIDER_ORDER.length);

let saved = null;
const waiting = await runAgentFailover({
  input: 'safe test prompt', env: {},
  fetchImpl: async () => { throw new Error('must not call network without keys'); },
  saveCheckpoint: async (value) => { saved = value; },
});
assert.equal(waiting.status, 'waiting-for-secret');
assert.equal(waiting.createsNewTask, false);
assert.equal(saved.status, 'waiting-for-secret');

const allQuota = await runAgentFailover({
  input: 'safe test prompt', env,
  fetchImpl: async () => new Response('quota exceeded', { status: 429 }),
  saveCheckpoint: async (value) => checkpoints.push(value),
});
assert.equal(allQuota.status, 'waiting-for-quota');
assert.equal(allQuota.createsNewTask, false);
assert.equal(checkpoints.at(-1).status, 'waiting-for-quota');
console.log('Agent runtime tests passed: ordered APIs, checkpointed quota failover, missing-key wait, all-quota wait.');
