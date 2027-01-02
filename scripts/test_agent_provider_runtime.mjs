import assert from 'node:assert/strict';
import { AGENT_PROVIDERS, AGENT_WORKERS, GEMINI_MANAGER } from './agent_provider_config.mjs';
import { PROVIDER_ORDER, MAX_PACKET_BYTES, packetizeSafeParts, providerRequest, runAgentFailover } from './agent_provider_runtime.mjs';

const expected = [
  'groq','zai-glm-flash','modelscope','nvidia-nim','openrouter',
  'cloudflare-workers-ai','vercel-ai-gateway','pollinations','siliconflow',
  'cohere','runner-local-oss',
];
assert.equal(GEMINI_MANAGER.id, 'gemini-manager');
assert.ok(AGENT_WORKERS.length > 0);
assert.equal(new Set(AGENT_WORKERS.map(provider => provider.id)).size, AGENT_WORKERS.length);
assert.deepEqual(PROVIDER_ORDER.map((provider) => provider.id), expected);
assert.equal(AGENT_PROVIDERS.length, PROVIDER_ORDER.length);
assert.equal(new Set(PROVIDER_ORDER.map((provider) => provider.id)).size, PROVIDER_ORDER.length);

const keys = {
  GROQ_API_KEY:'groq', ZAI_API_KEY:'zai', MODELSCOPE_API_KEY:'ms',
  NVIDIA_API_KEY:'nim', OPENROUTER_API_KEY:'or', CLOUDFLARE_API_TOKEN:'cf',
  CLOUDFLARE_ACCOUNT_ID:'account', VERCEL_AI_GATEWAY_API_KEY:'vercel',
  POLLINATIONS_API_KEY:'pollinations', SILICONFLOW_API_KEY:'sf',
  COHERE_API_KEY:'cohere', RUNNER_LOCAL_MODEL_ENABLED:'true',
};
for (const provider of PROVIDER_ORDER) assert.ok(providerRequest(provider, 'safe packet', keys), provider.id + ' request missing');
assert.equal(providerRequest(PROVIDER_ORDER[0], 'safe packet', {}), null);

const large = 'सुरक्षित-निर्देश🙂'.repeat(2000);
const packets = packetizeSafeParts([large], MAX_PACKET_BYTES);
assert.ok(packets.length > 1);
assert.ok(packets.every((packet) => Buffer.byteLength(packet, 'utf8') <= MAX_PACKET_BYTES));
assert.throws(() => providerRequest(PROVIDER_ORDER[0], 'x'.repeat(MAX_PACKET_BYTES + 1), keys));

const checkpoints = [];
const calls = [];
const failoverInput = ['packet one', 'packet two'];
const failover = await runAgentFailover({
  input: failoverInput, env: keys,
  fetchImpl: async (url) => {
    calls.push(url);
    if (calls.length <= 9) return new Response('quota exceeded', { status: 429 });
    if (url.includes('api.cohere.com')) {
      return new Response(JSON.stringify({ message: { content: [{ type: 'text', text: 'Cohere packet one' }] } }), { status: 200 });
    }
    if (url.includes('127.0.0.1:11434')) {
      return new Response(JSON.stringify({ message: { content: 'Runner packet two' } }), { status: 200 });
    }
    return new Response(JSON.stringify({ choices: [{ message: { content: 'Worker packet two' } }] }), { status: 200 });
  },
  saveCheckpoint: async (state) => checkpoints.push(state),
});
assert.equal(failover.status, 'completed');
assert.equal(failover.packetCount, failoverInput.length);
assert.ok(calls.length >= AGENT_WORKERS.length);
assert.ok(checkpoints.some((state) => state.nextProviderIndex >= AGENT_WORKERS.length && state.nextPacketIndex === 0));
assert.ok(checkpoints.some((state) => state.nextPacketIndex === 1 && state.nextProviderIndex === 0));
assert.equal(checkpoints.at(-1).status, 'waiting-for-admin');

let secretCheckpoint;
const noKeys = await runAgentFailover({
  input: ['safe packet'], env: {},
  fetchImpl: async () => { throw new Error('network must not be called without credentials'); },
  saveCheckpoint: async (state) => { secretCheckpoint = state; },
});
assert.equal(noKeys.status, 'waiting-for-secret');
assert.equal(noKeys.createsNewTask, false);
assert.equal(secretCheckpoint.status, 'waiting-for-secret');

const localOnly = await runAgentFailover({
  input: ['local fallback packet'],
  env: { RUNNER_LOCAL_MODEL_ENABLED: 'true' },
  fetchImpl: async (url) => {
    assert.match(url, /127\.0\.0\.1:11434/);
    return new Response(JSON.stringify({ message: { content: 'local model response' } }), { status: 200 });
  },
  saveCheckpoint: async () => {},
});
assert.equal(localOnly.status, 'completed');
assert.equal(localOnly.provider, 'runner-local-oss');

const allQuota = await runAgentFailover({
  input: ['safe packet'], env: keys,
  fetchImpl: async () => new Response('quota exceeded', { status: 429 }),
  saveCheckpoint: async (state) => checkpoints.push(state),
});
assert.equal(allQuota.status, 'waiting-for-quota');
assert.equal(allQuota.createsNewTask, false);
assert.equal(checkpoints.at(-1).status, 'waiting-for-quota');
console.log('PASS: all configured workers, Cohere last fallback, Runner-local OSS, 8,000-byte packet cap, same-packet quota handoff, missing-key skip, all-quota wait.');
