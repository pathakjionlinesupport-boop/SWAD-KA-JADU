// Free-agent API runner. Credentials are read only from process environment.
// The caller owns checkpoint persistence; this module never creates or changes Tasks.
export const PROVIDER_ORDER = Object.freeze([
  { id: 'google-gemini', key: 'GEMINI_API_KEY', account: null },
  { id: 'groq', key: 'GROQ_API_KEY', account: null },
  { id: 'openrouter', key: 'OPENROUTER_API_KEY', account: null },
  { id: 'cloudflare-workers-ai', key: 'CLOUDFLARE_API_TOKEN', account: 'CLOUDFLARE_ACCOUNT_ID' },
]);

export function providerRequest(provider, input, env = process.env) {
  const text = String(input || '').trim();
  if (!text) throw new Error('Agent input is empty.');
  const key = String(env[provider.key] || '').trim();
  const account = provider.account ? String(env[provider.account] || '').trim() : '';
  if (!key || (provider.account && !account)) return null;

  if (provider.id === 'google-gemini') {
    const model = env.GEMINI_MODEL || 'gemini-2.0-flash';
    return {
      url: `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`,
      headers: { 'content-type': 'application/json', 'x-goog-api-key': key },
      body: { contents: [{ role: 'user', parts: [{ text }] }] },
      extract: (data) => data?.candidates?.[0]?.content?.parts?.map((part) => part.text || '').join('') || '',
    };
  }
  if (provider.id === 'groq' || provider.id === 'openrouter') {
    const model = env[provider.id === 'groq' ? 'GROQ_MODEL' : 'OPENROUTER_MODEL']
      || (provider.id === 'groq' ? 'llama-3.1-8b-instant' : 'meta-llama/llama-3.3-70b-instruct:free');
    return {
      url: provider.id === 'groq' ? 'https://api.groq.com/openai/v1/chat/completions' : 'https://openrouter.ai/api/v1/chat/completions',
      headers: { authorization: `Bearer ${key}`, 'content-type': 'application/json' },
      body: { model, messages: [{ role: 'user', content: text }] },
      extract: (data) => data?.choices?.[0]?.message?.content || '',
    };
  }
  if (provider.id === 'cloudflare-workers-ai') {
    const model = env.CLOUDFLARE_MODEL || '@cf/meta/llama-3.1-8b-instruct';
    return {
      url: `https://api.cloudflare.com/client/v4/accounts/${encodeURIComponent(account)}/ai/run/${encodeURIComponent(model)}`,
      headers: { authorization: `Bearer ${key}`, 'content-type': 'application/json' },
      body: { messages: [{ role: 'user', content: text }] },
      extract: (data) => data?.result?.response || data?.result?.text || '',
    };
  }
  throw new Error('Unknown Agent provider.');
}

function quotaExhausted(status, body) {
  return status === 429 || (status === 403 && /quota|rate.?limit|resource.?exhausted/i.test(body));
}

export async function runAgentFailover({
  input, env = process.env, fetchImpl = fetch,
  loadCheckpoint = async () => null, saveCheckpoint = async () => {},
}) {
  const checkpoint = await loadCheckpoint();
  const startAt = Math.max(0, Number(checkpoint?.nextProviderIndex || 0));
  const history = Array.isArray(checkpoint?.history) ? [...checkpoint.history] : [];
  let configured = 0;
  let quotaBlocked = 0;

  for (let index = startAt; index < PROVIDER_ORDER.length; index += 1) {
    const provider = PROVIDER_ORDER[index];
    const request = providerRequest(provider, input, env);
    if (!request) {
      history.push({ provider: provider.id, status: 'waiting-for-secret' });
      continue;
    }
    configured += 1;
    const response = await fetchImpl(request.url, {
      method: 'POST', headers: request.headers, body: JSON.stringify(request.body),
    });
    const body = await response.text();
    if (quotaExhausted(response.status, body)) {
      quotaBlocked += 1;
      const next = { nextProviderIndex: index + 1, history: [...history, { provider: provider.id, status: 'quota-exhausted' }] };
      if (index + 1 < PROVIDER_ORDER.length) await saveCheckpoint(next);
      history.push({ provider: provider.id, status: 'quota-exhausted' });
      continue;
    }
    if (!response.ok) {
      const blocked = { nextProviderIndex: index, status: 'blocked', history: [...history, { provider: provider.id, status: 'blocked', httpStatus: response.status }] };
      await saveCheckpoint(blocked);
      return { status: 'blocked', provider: provider.id, httpStatus: response.status, history: blocked.history };
    }
    let data;
    try { data = JSON.parse(body); } catch {
      const blocked = { nextProviderIndex: index, status: 'blocked', history: [...history, { provider: provider.id, status: 'invalid-json' }] };
      await saveCheckpoint(blocked);
      return { status: 'blocked', provider: provider.id, reason: 'invalid-json', history: blocked.history };
    }
    const output = request.extract(data);
    if (!String(output || '').trim()) {
      const blocked = { nextProviderIndex: index, status: 'blocked', history: [...history, { provider: provider.id, status: 'empty-response' }] };
      await saveCheckpoint(blocked);
      return { status: 'blocked', provider: provider.id, reason: 'empty-response', history: blocked.history };
    }
    const done = { nextProviderIndex: PROVIDER_ORDER.length, status: 'waiting-for-admin', resultSummary: String(output).slice(0, 3000), history: [...history, { provider: provider.id, status: 'completed' }] };
    await saveCheckpoint(done);
    return { status: 'completed', provider: provider.id, output, history: done.history };
  }

  const status = configured === 0 ? 'waiting-for-secret' : (quotaBlocked === configured ? 'waiting-for-quota' : 'waiting');
  const waiting = { nextProviderIndex: 0, history, status };
  await saveCheckpoint(waiting);
  return { status, history, createsNewTask: false };
}
