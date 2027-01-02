import { AGENT_PROVIDERS } from './agent_provider_config.mjs';

// Gemini is deliberately not a worker. It manages and reviews; these are
// the nine workers followed by Cohere and the Runner-local OSS fallback.
export const PROVIDER_ORDER = AGENT_PROVIDERS;
export const MAX_PACKET_BYTES = 8000;

export function packetizeSafeParts(parts, maxBytes = MAX_PACKET_BYTES) {
  if (!Array.isArray(parts) || !Number.isInteger(maxBytes) || maxBytes < 256 || maxBytes > MAX_PACKET_BYTES) {
    throw new Error('Invalid safe packet input or packet byte limit.');
  }
  const packets = [];
  for (const part of parts) {
    const text = String(part || '');
    if (!text.trim()) continue;
    let chunk = '';
    let bytes = 0;
    for (const char of text) {
      const size = Buffer.byteLength(char, 'utf8');
      if (size > maxBytes) throw new Error('One Unicode character exceeds the safe packet size.');
      if (bytes + size > maxBytes && chunk) {
        packets.push(chunk);
        chunk = '';
        bytes = 0;
      }
      chunk += char;
      bytes += size;
    }
    if (chunk.trim()) packets.push(chunk);
  }
  for (const packet of packets) {
    if (Buffer.byteLength(packet, 'utf8') > maxBytes) throw new Error('Safe packet exceeded 8,000 bytes.');
  }
  return packets;
}

function openAiRequest(url, model, key, text) {
  return {
    url,
    headers: { authorization: 'Bearer ' + key, 'content-type': 'application/json' },
    body: { model, messages: [{ role: 'user', content: text }] },
    extract: (data) => data?.choices?.[0]?.message?.content || '',
  };
}

export function providerRequest(provider, input, env = process.env) {
  const text = String(input || '').trim();
  if (!text || Buffer.byteLength(text, 'utf8') > MAX_PACKET_BYTES) {
    throw new Error('Agent packet is empty or exceeds 8,000 bytes.');
  }
  if (provider.id === 'runner-local-oss') {
    if (String(env.RUNNER_LOCAL_MODEL_ENABLED || '') !== 'true') return null;
    const model = env.RUNNER_LOCAL_MODEL || 'qwen2.5:0.5b';
    return {
      url: (env.RUNNER_LOCAL_MODEL_URL || 'http://127.0.0.1:11434/api/chat').replace(/\/$/, ''),
      headers: { 'content-type': 'application/json' },
      body: { model, stream: false, messages: [{ role: 'user', content: text }] },
      extract: (data) => data?.message?.content || '',
    };
  }
  const key = String(env[provider.keyEnv] || '').trim();
  const account = provider.accountEnv ? String(env[provider.accountEnv] || '').trim() : '';
  if (!key || (provider.accountEnv && !account)) return null;

  switch (provider.id) {
    case 'groq':
      return openAiRequest('https://api.groq.com/openai/v1/chat/completions', env.GROQ_MODEL || 'llama-3.1-8b-instant', key, text);
    case 'zai-glm-flash':
      return openAiRequest('https://api.z.ai/api/paas/v4/chat/completions', env.ZAI_MODEL || 'glm-4.5-flash', key, text);
    case 'modelscope':
      return openAiRequest('https://api-inference.modelscope.cn/v1/chat/completions', env.MODELSCOPE_MODEL || 'Qwen/Qwen2.5-7B-Instruct', key, text);
    case 'nvidia-nim':
      return openAiRequest('https://integrate.api.nvidia.com/v1/chat/completions', env.NVIDIA_MODEL || 'meta/llama-3.1-8b-instruct', key, text);
    case 'openrouter':
      return openAiRequest('https://openrouter.ai/api/v1/chat/completions', env.OPENROUTER_MODEL || 'meta-llama/llama-3.3-70b-instruct:free', key, text);
    case 'cloudflare-workers-ai': {
      const model = env.CLOUDFLARE_MODEL || '@cf/meta/llama-3.1-8b-instruct';
      return {
        url: 'https://api.cloudflare.com/client/v4/accounts/' + encodeURIComponent(account) + '/ai/run/' + encodeURIComponent(model),
        headers: { authorization: 'Bearer ' + key, 'content-type': 'application/json' },
        body: { messages: [{ role: 'user', content: text }] },
        extract: (data) => data?.result?.response || data?.result?.text || '',
      };
    }
    case 'vercel-ai-gateway':
      return openAiRequest('https://ai-gateway.vercel.sh/v1/chat/completions', env.VERCEL_AI_GATEWAY_MODEL || 'openai/gpt-4o-mini', key, text);
    case 'pollinations':
      return openAiRequest('https://gen.pollinations.ai/v1/chat/completions', env.POLLINATIONS_MODEL || 'openai', key, text);
    case 'siliconflow':
      return openAiRequest('https://api.siliconflow.cn/v1/chat/completions', env.SILICONFLOW_MODEL || 'Qwen/Qwen2.5-7B-Instruct', key, text);
    case 'cohere':
      return {
        url: 'https://api.cohere.com/v2/chat',
        headers: { authorization: 'Bearer ' + key, 'content-type': 'application/json' },
        body: { model: env.COHERE_MODEL || 'command-r-08-2024', messages: [{ role: 'user', content: text }] },
        extract: (data) => (data?.message?.content || []).map((part) => part.text || '').join(''),
      };
    default:
      throw new Error('Unknown Agent provider.');
  }
}

function isQuota(status, body) {
  return status === 429 || (status === 403 && /quota|rate.?limit|resource.?exhausted/i.test(body));
}

export async function runAgentFailover({
  input, env = process.env, fetchImpl = fetch,
  loadCheckpoint = async () => null, saveCheckpoint = async () => {},
}) {
  const packets = Array.isArray(input) ? input : [input];
  if (!packets.length || packets.some((packet) => !String(packet || '').trim() || Buffer.byteLength(String(packet), 'utf8') > MAX_PACKET_BYTES)) {
    throw new Error('Each Agent packet must be non-empty and at most 8,000 bytes.');
  }
  const checkpoint = await loadCheckpoint() || {};
  let packetIndex = Math.max(0, Number(checkpoint.nextPacketIndex || 0));
  let providerIndex = Math.max(0, Number(checkpoint.nextProviderIndex || 0));
  const history = Array.isArray(checkpoint.history) ? [...checkpoint.history].slice(-100) : [];
  const outputs = [];

  while (packetIndex < packets.length) {
    let completedPacket = false;
    let configured = 0;
    let quotaCount = 0;
    let temporaryFailures = 0;
    for (let index = providerIndex; index < PROVIDER_ORDER.length; index += 1) {
      const provider = PROVIDER_ORDER[index];
      const request = providerRequest(provider, packets[packetIndex], env);
      if (!request) {
        history.push({ provider: provider.id, status: 'waiting-for-secret' });
        continue;
      }
      configured += 1;
      let response;
      let body;
      try {
        response = await fetchImpl(request.url, {
          method: 'POST', headers: request.headers, body: JSON.stringify(request.body),
          signal: AbortSignal.timeout(Number(env.AGENT_PROVIDER_TIMEOUT_MS || 90000)),
        });
        body = await response.text();
      } catch {
        temporaryFailures += 1;
        history.push({ provider: provider.id, status: 'unreachable' });
        const next = index + 1;
        await saveCheckpoint({
          status: 'handoff', nextProviderIndex: next, nextPacketIndex: packetIndex,
          history: history.slice(-100),
        });
        continue;
      }
      if (isQuota(response.status, body)) {
        quotaCount += 1;
        history.push({ provider: provider.id, status: 'quota-exhausted' });
        await saveCheckpoint({
          status: 'handoff', nextProviderIndex: index + 1, nextPacketIndex: packetIndex,
          history: history.slice(-100),
        });
        continue;
      }
      if (!response.ok) {
        if (response.status >= 500 || response.status === 408) {
          temporaryFailures += 1;
          history.push({ provider: provider.id, status: 'temporary-http-error', httpStatus: response.status });
          await saveCheckpoint({
            status: 'handoff', nextProviderIndex: index + 1, nextPacketIndex: packetIndex,
            history: history.slice(-100),
          });
          continue;
        }
        await saveCheckpoint({
          status: 'blocked', nextProviderIndex: index, nextPacketIndex: packetIndex,
          history: [...history, { provider: provider.id, status: 'blocked', httpStatus: response.status }].slice(-100),
        });
        return { status: 'blocked', provider: provider.id, httpStatus: response.status, history };
      }
      let data;
      try { data = JSON.parse(body); } catch {
        temporaryFailures += 1;
        history.push({ provider: provider.id, status: 'invalid-json' });
        await saveCheckpoint({ status: 'handoff', nextProviderIndex: index + 1, nextPacketIndex: packetIndex, history: history.slice(-100) });
        continue;
      }
      const output = String(request.extract(data) || '').trim();
      if (!output) {
        temporaryFailures += 1;
        history.push({ provider: provider.id, status: 'empty-response' });
        await saveCheckpoint({ status: 'handoff', nextProviderIndex: index + 1, nextPacketIndex: packetIndex, history: history.slice(-100) });
        continue;
      }
      outputs.push(output.slice(0, 2500));
      history.push({ provider: provider.id, status: 'completed', packet: packetIndex });
      packetIndex += 1;
      providerIndex = 0;
      await saveCheckpoint({
        status: packetIndex === packets.length ? 'waiting-for-admin' : 'in-progress',
        nextProviderIndex: 0, nextPacketIndex: packetIndex,
        resultSummary: outputs.join('\n').slice(0, 20000),
        history: history.slice(-100),
      });
      completedPacket = true;
      break;
    }
    if (!completedPacket) {
      const status = configured === 0 ? 'waiting-for-secret' : (quotaCount === configured ? 'waiting-for-quota' : (temporaryFailures ? 'waiting-for-provider' : 'waiting-for-secret'));
      await saveCheckpoint({
        status, nextProviderIndex: 0, nextPacketIndex: packetIndex,
        history: history.slice(-100),
      });
      return { status, history, packetIndex, createsNewTask: false };
    }
  }
  return {
    status: 'completed',
    provider: history.filter((item) => item.status === 'completed').at(-1)?.provider || null,
    output: outputs.join('\n').slice(0, 20000),
    history,
    packetCount: packets.length,
    createsNewTask: false,
  };
}
