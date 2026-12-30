const json = (data, status = 200) => new Response(JSON.stringify(data), {
  status, headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" },
});
const enc = new TextEncoder();
const hex = (bytes) => [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, "0")).join("");
const randomHex = (size = 32) => hex(crypto.getRandomValues(new Uint8Array(size)));
const b64url = (value) => {
  const normalized = value.replace(/-/g, "+").replace(/_/g, "/");
  return Uint8Array.from(atob(normalized.padEnd(Math.ceil(normalized.length / 4) * 4, "=")), (c) => c.charCodeAt(0));
};
async function hmac(value, secret) {
  if (!secret) throw new Error("PIN_PEPPER secret missing");
  const key = await crypto.subtle.importKey("raw", enc.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return hex(await crypto.subtle.sign("HMAC", key, enc.encode(value)));
}
async function verifyFirebaseIdToken(token, env) {
  const parts = (token || "").split(".");
  if (parts.length !== 3) throw new Error("Firebase ID token missing");
  const header = JSON.parse(new TextDecoder().decode(b64url(parts[0])));
  const claims = JSON.parse(new TextDecoder().decode(b64url(parts[1])));
  if (header.alg !== "RS256" || !header.kid) throw new Error("Unsupported Firebase token");
  const keysResponse = await fetch("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com");
  if (!keysResponse.ok) throw new Error("Firebase signing keys unavailable");
  const keys = await keysResponse.json();
  const jwk = (keys.keys || []).find((key) => key.kid === header.kid);
  if (!jwk) throw new Error("Firebase token signing key not found");
  const publicKey = await crypto.subtle.importKey("jwk", jwk, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["verify"]);
  const valid = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", publicKey, b64url(parts[2]), enc.encode(parts[0] + "." + parts[1]));
  const now = Math.floor(Date.now() / 1000);
  if (!valid || claims.aud !== (env.FIREBASE_PROJECT_ID || "swad-ka-jadu") ||
      claims.iss !== "https://securetoken.google.com/" + (env.FIREBASE_PROJECT_ID || "swad-ka-jadu") ||
      !claims.sub || claims.exp <= now || claims.iat > now + 60 ||
      claims.email_verified !== true ||
      (claims.email || "").toLowerCase() !== (env.ADMIN_EMAIL || "").toLowerCase()) {
    throw new Error("Verified Admin Firebase session required");
  }
  return claims;
}
async function adminClaims(request, env) {
  const token = (request.headers.get("authorization") || "").replace(/^Bearer\s+/i, "");
  if (!token) throw new Error("Firebase sign-in required");
  return verifyFirebaseIdToken(token, env);
}
async function parseBody(request) {
  const body = await request.json();
  if (!body || typeof body !== "object" || Array.isArray(body)) throw new Error("Invalid request body");
  return body;
}
function validPin(pin) { return typeof pin === "string" && /^\d{6,12}$/.test(pin); }
async function bootstrap(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.pin)) return json({ error: "PIN 6 से 12 अंकों का होना चाहिए।" }, 400);
  const existing = await env.DB.prepare("SELECT pin_hash FROM owner_security WHERE id = 1").first();
  if (existing?.pin_hash) return json({ error: "PIN पहले ही सेट है; बदलने के लिए पुराना PIN जरूरी है।" }, 409);
  const pinHash = await hmac(body.pin, env.PIN_PEPPER);
  await env.DB.prepare("UPDATE owner_security SET pin_hash = ?, failed_attempts = 0, locked = 0, reset_token_hash = NULL, reset_expires_at = NULL, reset_email_verified = 0 WHERE id = 1").bind(pinHash).run();
  return json({ ok: true, message: "पहला PIN सर्वर पर सुरक्षित रूप से सेट हुआ।" });
}
async function verifyPinValue(pin, env) {
  const row = await env.DB.prepare("SELECT pin_hash, locked FROM owner_security WHERE id = 1").first();
  if (!row?.pin_hash) return { response: json({ error: "पहले Admin PIN सेट करें।" }, 409) };
  if (row.locked === 1) return { response: json({ error: "कमांड लॉक है। Firebase ईमेल लिंक से सत्यापन जरूरी है।" }, 423) };
  if (await hmac(pin, env.PIN_PEPPER) !== row.pin_hash) {
    const state = await env.DB.prepare("UPDATE owner_security SET failed_attempts = MIN(failed_attempts + 1, 3), locked = CASE WHEN failed_attempts + 1 >= 3 THEN 1 ELSE locked END WHERE id = 1 RETURNING failed_attempts, locked").first();
    if (state?.locked === 1) {
      const nonce = randomHex(32);
      await env.DB.prepare("UPDATE owner_security SET reset_token_hash = ?, reset_expires_at = ?, reset_email_verified = 0 WHERE id = 1")
        .bind(await hmac(nonce, env.PIN_PEPPER), Math.floor(Date.now() / 1000) + 600).run();
      return { response: json({ locked: true, emailVerificationRequired: true, unlockNonce: nonce,
        message: "तीन गलत PIN प्रयास। कमांड लॉक है। Admin के सत्यापित Firebase ईमेल पर लिंक भेजें।" }, 423) };
    }
    return { response: json({ ok: false, attemptsRemaining: 3 - (state?.failed_attempts || 0) }, 401) };
  }
  return { ok: true };
}
async function verifyPin(request, env, command = false) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.pin)) return json({ error: "PIN गलत है।" }, 400);
  if (command && body.biometricConfirmed !== true) return json({ error: "संवेदनशील कमांड से पहले डिवाइस फिंगरप्रिंट जरूरी है।" }, 403);
  const checked = await verifyPinValue(body.pin, env);
  if (checked.response) return checked.response;
  await env.DB.prepare("UPDATE owner_security SET failed_attempts = 0 WHERE id = 1").run();
  return json({ ok: true, authorized: true, message: command ? "PIN और डिवाइस biometric पुष्टि स्वीकार हुई।" : "PIN सही है।" });
}
async function unlockEmail(request, env) {
  const claims = await adminClaims(request, env);
  const body = await parseBody(request);
  const nonce = typeof body.unlockNonce === "string" ? body.unlockNonce : "";
  const row = await env.DB.prepare("SELECT reset_token_hash, reset_expires_at FROM owner_security WHERE id = 1").first();
  if (!nonce || !row?.reset_token_hash || row.reset_expires_at < Math.floor(Date.now() / 1000) ||
      await hmac(nonce, env.PIN_PEPPER) !== row.reset_token_hash) return json({ error: "सत्यापन अनुरोध गलत या समाप्त है।" }, 410);
  await env.DB.prepare("UPDATE owner_security SET reset_email_verified = 1 WHERE id = 1").run();
  return json({ ok: true, emailVerified: true, adminEmail: claims.email, message: "Firebase ने Admin ईमेल सत्यापित किया। अब फिंगरप्रिंट पुष्टि के बाद नया PIN बनाएँ।" });
}
async function resetPin(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.newPin) || body.biometricConfirmed !== true) return json({ error: "नया PIN 6-12 अंक और डिवाइस फिंगरप्रिंट पुष्टि जरूरी है।" }, 400);
  const row = await env.DB.prepare("SELECT reset_email_verified, reset_expires_at FROM owner_security WHERE id = 1").first();
  if (row?.reset_email_verified !== 1 || !row.reset_expires_at || row.reset_expires_at < Math.floor(Date.now() / 1000)) return json({ error: "पहले Firebase ईमेल लिंक सत्यापित करें।" }, 403);
  await env.DB.prepare("UPDATE owner_security SET pin_hash = ?, failed_attempts = 0, locked = 0, reset_token_hash = NULL, reset_expires_at = NULL, reset_email_verified = 0 WHERE id = 1")
    .bind(await hmac(body.newPin, env.PIN_PEPPER)).run();
  return json({ ok: true, message: "नया PIN सेट हुआ और लॉक खुल गया।" });
}
async function changePin(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.oldPin) || !validPin(body.newPin) || body.biometricConfirmed !== true) return json({ error: "पुराना PIN, नया PIN और फिंगरप्रिंट पुष्टि जरूरी है।" }, 400);
  const checked = await verifyPinValue(body.oldPin, env);
  if (checked.response) return checked.response;
  await env.DB.prepare("UPDATE owner_security SET pin_hash = ?, failed_attempts = 0 WHERE id = 1")
    .bind(await hmac(body.newPin, env.PIN_PEPPER)).run();
  return json({ ok: true, message: "नया PIN सेव हुआ।" });
}
async function geminiChat(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  const prompt = typeof body.prompt === "string" ? body.prompt.trim() : "";
  if (!prompt || prompt.length > 12000) return json({ error: "सवाल खाली है या बहुत लंबा है।" }, 400);
  if (!env.GEMINI_API_KEY) return json({ error: "Cloudflare Worker में GEMINI_API_KEY secret सेट नहीं है।" }, 503);
  const model = env.GEMINI_MODEL || "gemini-2.5-flash-lite";
  const response = await fetch("https://generativelanguage.googleapis.com/v1beta/models/" + encodeURIComponent(model) + ":generateContent", {
    method: "POST",
    headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
    body: JSON.stringify({ contents: [{ role: "user", parts: [{ text: prompt }] }], generationConfig: { maxOutputTokens: 2400 } }),
  });
  const data = await response.json();
  if (!response.ok) return json({ error: "Gemini API ने अनुरोध स्वीकार नहीं किया।", status: response.status, details: data.error?.message || "" }, response.status === 429 ? 429 : 502);
  const answer = (data.candidates?.[0]?.content?.parts || []).map((part) => part.text || "").join("").trim();
  if (!answer) return json({ error: "Gemini ने खाली जवाब दिया।" }, 502);
  return json({ ok: true, answer });
}

async function githubRequest(env, path, options = {}) {
  if (!env.GITHUB_TOKEN) throw new Error("Cloudflare Worker में GITHUB_TOKEN secret सेट नहीं है।");
  const response = await fetch("https://api.github.com/repos/pathakjionlinesupport-boop/SWAD-KA-JADU" + path, {
    ...options,
    headers: {
      "accept": "application/vnd.github+json",
      "authorization": "Bearer " + env.GITHUB_TOKEN,
      "x-github-api-version": "2022-11-28",
      "user-agent": "SEVA-SANGAM-Admin-Control",
      ...(options.headers || {}),
    },
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error("GitHub API " + response.status + ": " + (data.message || "request failed"));
  return data;
}
async function githubBuilds(request, env) {
  await adminClaims(request, env);
  const data = await githubRequest(env, "/actions/runs?branch=main&per_page=8");
  const runs = (data.workflow_runs || []).filter((run) =>
    (run.name || "").toLowerCase().includes("build") || (run.path || "").includes("build.yml")
  ).slice(0, 5).map((run) => ({
    runNumber: run.run_number,
    status: run.status,
    conclusion: run.conclusion,
    url: run.html_url,
    sha: run.head_sha,
    createdAt: run.created_at,
  }));
  return json({ ok: true, runs });
}
async function githubRollback(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!/^([0-9a-f]{40})$/.test(body.targetCommit || "") || !validPin(body.pin) || body.biometricConfirmed !== true) {
    return json({ error: "Rollback के लिए Build commit SHA, Admin PIN और fingerprint पुष्टि जरूरी है।" }, 400);
  }
  const checked = await verifyPinValue(body.pin, env);
  if (checked.response) return checked.response;
  const dispatch = await fetch("https://api.github.com/repos/pathakjionlinesupport-boop/SWAD-KA-JADU/actions/workflows/admin-rollback.yml/dispatches", {
    method: "POST",
    headers: {
      "accept": "application/vnd.github+json",
      "authorization": "Bearer " + env.GITHUB_TOKEN,
      "x-github-api-version": "2022-11-28",
      "user-agent": "SEVA-SANGAM-Admin-Control",
      "content-type": "application/json",
    },
    body: JSON.stringify({ ref: "main", inputs: { target_commit: body.targetCommit } }),
  });
  if (dispatch.status !== 204) {
    const detail = await dispatch.text();
    return json({ error: "GitHub rollback workflow शुरू नहीं हुआ।", detail: detail.slice(0, 500) }, dispatch.status || 502);
  }
  await env.DB.prepare("UPDATE owner_security SET failed_attempts = 0 WHERE id = 1").run();
  return json({ ok: true, message: "Rollback workflow शुरू हुआ। पूरा Build सफल होने तक ऐप का वर्तमान संस्करण नहीं बदलेगा।" });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    try {
      if (request.method === "GET" && url.pathname === "/health") return json({ ok: true, service: "seva-sangam-admin-control", mode: "firebase-authenticated" });
      if (request.method === "POST" && url.pathname === "/chat") return await geminiChat(request, env);
      if (request.method === "POST" && url.pathname === "/pin/bootstrap") return await bootstrap(request, env);
      if (request.method === "POST" && url.pathname === "/pin/verify") return await verifyPin(request, env);
      if (request.method === "POST" && url.pathname === "/pin/command") return await verifyPin(request, env, true);
      if (request.method === "POST" && url.pathname === "/pin/change") return await changePin(request, env);
      if (request.method === "POST" && url.pathname === "/pin/unlock") return await unlockEmail(request, env);
      if (request.method === "POST" && url.pathname === "/pin/reset") return await resetPin(request, env);
      if (request.method === "GET" && url.pathname === "/github/builds") return await githubBuilds(request, env);
      if (request.method === "POST" && url.pathname === "/github/rollback") return await githubRollback(request, env);
      return json({ error: "Not found" }, 404);
    } catch (error) {
      return json({ error: error.message || "Internal error" }, 401);
    }
  },
};
