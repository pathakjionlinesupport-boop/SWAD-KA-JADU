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
async function verifyFirebaseIdToken(token, env, adminOnly = true) {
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
      (adminOnly && (claims.email || "").toLowerCase() !== (env.ADMIN_EMAIL || "").toLowerCase())) {
    throw new Error("Verified Admin Firebase session required");
  }
  return claims;
}
async function adminClaims(request, env) {
  const token = (request.headers.get("authorization") || "").replace(/^Bearer\s+/i, "");
  if (!token) throw new Error("Firebase sign-in required");
  return verifyFirebaseIdToken(token, env);
}
async function customerClaims(request, env) {
  const token = (request.headers.get("authorization") || "").replace(/^Bearer\s+/i, "");
  if (!token) throw new Error("Firebase customer sign-in required");
  return verifyFirebaseIdToken(token, env, false);
}
async function parseBody(request) {
  const body = await request.json();
  if (!body || typeof body !== "object" || Array.isArray(body)) throw new Error("Invalid request body");
  return body;
}
function validPin(pin) { return typeof pin === "string" && /^\d{6,12}$/.test(pin); }

function decodeBase64(value) {
  const raw = atob(value);
  return Uint8Array.from(raw, (character) => character.charCodeAt(0));
}
function derEcdsaToRaw(der) {
  let offset = 0;
  if (der[offset++] !== 0x30) throw new Error("Invalid ECDSA signature sequence");
  let sequenceLength = der[offset++];
  if (sequenceLength & 0x80) {
    const count = sequenceLength & 0x7f;
    sequenceLength = 0;
    for (let i = 0; i < count; i++) sequenceLength = (sequenceLength << 8) | der[offset++];
  }
  if (der[offset++] !== 0x02) throw new Error("Invalid ECDSA R value");
  const rLength = der[offset++];
  let r = der.slice(offset, offset + rLength); offset += rLength;
  if (der[offset++] !== 0x02) throw new Error("Invalid ECDSA S value");
  const sLength = der[offset++];
  let ss = der.slice(offset, offset + sLength);
  while (r.length > 32 && r[0] === 0) r = r.slice(1);
  while (ss.length > 32 && ss[0] === 0) ss = ss.slice(1);
  if (r.length > 32 || ss.length > 32) throw new Error("ECDSA signature component too long");
  const raw = new Uint8Array(64);
  raw.set(r, 32 - r.length);
  raw.set(ss, 64 - ss.length);
  return raw;
}
async function verifyDeviceAction(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  await verifyDeviceProof(body, env);
  return json({ ok: true, biometricVerified: true });
}
async function createDeviceChallenge(request, env) {
  await adminClaims(request, env);
  const challengeId = randomHex(16);
  const challenge = randomHex(32);
  await env.DB.prepare("INSERT INTO owner_challenges (challenge_id, challenge_hash, expires_at, used) VALUES (?, ?, ?, 0)")
    .bind(challengeId, await hmac(challenge, env.PIN_PEPPER), Math.floor(Date.now() / 1000) + 120).run();
  return json({ ok: true, challengeId, challenge });
}
async function verifyDeviceProof(body, env, useProvidedKey = false) {
  const challengeId = typeof body.challengeId === "string" ? body.challengeId : "";
  const challenge = typeof body.challenge === "string" ? body.challenge : "";
  const signature = typeof body.signature === "string" ? body.signature : "";
  if (!challengeId || !challenge || !signature) throw new Error("Fingerprint-bound device signature missing");
  const row = await env.DB.prepare("SELECT challenge_hash, expires_at, used FROM owner_challenges WHERE challenge_id = ?").bind(challengeId).first();
  if (!row || row.used !== 0 || row.expires_at < Math.floor(Date.now() / 1000) ||
      await hmac(challenge, env.PIN_PEPPER) !== row.challenge_hash) throw new Error("Device challenge invalid or expired");
  let publicKeySpki;
  if (useProvidedKey) {
    publicKeySpki = typeof body.publicKeySpki === "string" ? body.publicKeySpki : "";
  } else {
    const registered = await env.DB.prepare("SELECT public_key_jwk FROM owner_device_keys WHERE id = 1").first();
    publicKeySpki = registered?.public_key_jwk || "";
  }
  if (!publicKeySpki) throw new Error("Admin hardware device key is not registered");
  const publicKey = await crypto.subtle.importKey("spki", decodeBase64(publicKeySpki),
    { name: "ECDSA", namedCurve: "P-256" }, false, ["verify"]);
  const valid = await crypto.subtle.verify(
    { name: "ECDSA", hash: "SHA-256" },
    publicKey,
    derEcdsaToRaw(decodeBase64(signature)),
    enc.encode(challenge)
  );
  if (!valid) throw new Error("Android Keystore biometric signature rejected");
  await env.DB.prepare("UPDATE owner_challenges SET used = 1 WHERE challenge_id = ?").bind(challengeId).run();
  return publicKeySpki;
}

async function bootstrap(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.pin)) return json({ error: "PIN 6 से 12 अंकों का होना चाहिए।" }, 400);
  const existing = await env.DB.prepare("SELECT pin_hash FROM owner_security WHERE id = 1").first();
  if (existing?.pin_hash) return json({ error: "PIN पहले ही सेट है; बदलने के लिए पुराना PIN जरूरी है।" }, 409);
  const publicKeySpki = await verifyDeviceProof(body, env, true);
  const pinHash = await hmac(body.pin, env.PIN_PEPPER);
  await env.DB.prepare("INSERT INTO owner_device_keys (id, public_key_jwk, registered_at) VALUES (1, ?, ?) ON CONFLICT(id) DO UPDATE SET public_key_jwk = excluded.public_key_jwk, registered_at = excluded.registered_at")
    .bind(publicKeySpki, Math.floor(Date.now() / 1000)).run();
  await env.DB.prepare("UPDATE owner_security SET pin_hash = ?, failed_attempts = 0, locked = 0, reset_token_hash = NULL, reset_expires_at = NULL, reset_email_verified = 0 WHERE id = 1").bind(pinHash).run();
  return json({ ok: true, message: "पहला PIN सर्वर पर सुरक्षित रूप से सेट हुआ।" });
}
async function verifyPinValue(pin, env) {
  const row = await env.DB.prepare("SELECT pin_hash, locked FROM owner_security WHERE id = 1").first();
  if (!row?.pin_hash) return { response: json({ error: "पहले Admin PIN सेट करें।" }, 409) };
  if (row.locked === 1) {
    const nonce = randomHex(32);
    await env.DB.prepare("UPDATE owner_security SET reset_token_hash = ?, reset_expires_at = ?, reset_email_verified = 0 WHERE id = 1")
      .bind(await hmac(nonce, env.PIN_PEPPER), Math.floor(Date.now() / 1000) + 600).run();
    return { response: json({ locked: true, emailVerificationRequired: true, unlockNonce: nonce,
      message: "कमांड लॉक है। Firebase Email Link से सत्यापन करें।" }, 423) };
  }
  if (await hmac(pin, env.PIN_PEPPER) !== row.pin_hash) {
    const state = await env.DB.prepare("UPDATE owner_security SET failed_attempts = MIN(failed_attempts + 1, 3), locked = CASE WHEN failed_attempts + 1 >= 3 THEN 1 ELSE locked END WHERE id = 1 RETURNING failed_attempts, locked").first();
    if (state?.locked === 1) {
      const nonce = randomHex(32);
      await env.DB.prepare("UPDATE owner_security SET reset_token_hash = ?, reset_expires_at = ?, reset_email_verified = 0 WHERE id = 1")
        .bind(await hmac(nonce, env.PIN_PEPPER), Math.floor(Date.now() / 1000) + 600).run();
      return { response: json({ locked: true, emailVerificationRequired: true, unlockNonce: nonce,
        message: "तीन गलत PIN प्रयास। कमांड लॉक है। Admin के सत्यापित Firebase ईमेल पर लिंक भेजें।" }, 423) };
    }
    return { response: json({ ok: false, error: "Admin PIN मेल नहीं खाता। PIN दोबारा जाँचें।", attemptsRemaining: Math.max(0, 3 - (state?.failed_attempts || 0)), failedAttempts: state?.failed_attempts || 0 }, 401) };
  }
  return { ok: true };
}
async function verifyPin(request, env, command = false) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.pin)) return json({ error: "PIN गलत है।" }, 400);
  if (command) await verifyDeviceProof(body, env);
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
  if (!validPin(body.newPin)) return json({ error: "नया PIN 6-12 अंक का होना चाहिए।" }, 400);
  const publicKeySpki = await verifyDeviceProof(body, env, true);
  const row = await env.DB.prepare("SELECT reset_email_verified, reset_expires_at FROM owner_security WHERE id = 1").first();
  if (row?.reset_email_verified !== 1 || !row.reset_expires_at || row.reset_expires_at < Math.floor(Date.now() / 1000)) return json({ error: "पहले Firebase ईमेल लिंक सत्यापित करें।" }, 403);
  await env.DB.prepare("UPDATE owner_device_keys SET public_key_jwk = ?, registered_at = ? WHERE id = 1").bind(publicKeySpki, Math.floor(Date.now() / 1000)).run();
  await env.DB.prepare("UPDATE owner_security SET pin_hash = ?, failed_attempts = 0, locked = 0, reset_token_hash = NULL, reset_expires_at = NULL, reset_email_verified = 0 WHERE id = 1")
    .bind(await hmac(body.newPin, env.PIN_PEPPER)).run();
  return json({ ok: true, message: "नया PIN सेट हुआ और लॉक खुल गया।" });
}
async function changePin(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.oldPin) || !validPin(body.newPin)) return json({ error: "पुराना PIN और नया PIN जरूरी है।" }, 400);
  await verifyDeviceProof(body, env);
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
  const model = env.GEMINI_MODEL || "gemini-3.5-flash-lite";
  const response = await fetch("https://generativelanguage.googleapis.com/v1beta/models/" + encodeURIComponent(model) + ":generateContent", {
    method: "POST",
    headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
    body: JSON.stringify({ contents: [{ role: "user", parts: [{ text: prompt }] }], generationConfig: { maxOutputTokens: 2400 } }),
  });
  let data = {};
  try {
    data = await response.json();
  } catch (_) {
    data = {};
  }
  if (!response.ok) {
    const providerCode = data.error?.status || data.error?.code || "UNKNOWN";
    const providerMessage = data.error?.message || "Google ने कोई विवरण नहीं भेजा।";
    const safeMessage = String(providerMessage).replace(/[\\r\\n\\t]+/g, " ").slice(0, 700);
    return json({
      error: "Gemini API विफल: HTTP " + response.status + " (" + providerCode + ") — " + safeMessage,
      providerStatus: response.status,
      providerCode,
      details: safeMessage,
      model
    }, response.status === 429 ? 429 : 502);
  }
  const answer = (data.candidates?.[0]?.content?.parts || []).map((part) => part.text || "").join("").trim();
  if (!answer) return json({ error: "Gemini ने खाली जवाब दिया।" }, 502);
  return json({ ok: true, answer });
}

async function customerGeminiChat(request, env) {
  await customerClaims(request, env);
  const body = await parseBody(request);
  const prompt = typeof body.prompt === "string" ? body.prompt.trim() : "";
  if (!prompt || prompt.length > 6000) return json({ error: "सवाल खाली है या बहुत लंबा है।" }, 400);
  if (!env.GEMINI_API_KEY) return json({ error: "ग्राहक सहायता AI अभी कॉन्फ़िगर नहीं है।" }, 503);
  // This endpoint receives no Firestore data, Admin context, tools or action
  // payloads. It is deliberately text-only and separate from the Admin route.
  const response = await fetch("https://generativelanguage.googleapis.com/v1beta/models/" +
    encodeURIComponent(env.GEMINI_MODEL || "gemini-3.5-flash-lite") + ":generateContent", {
    method: "POST",
    headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text:
        "आप SEVA SANGAM के केवल ग्राहक सहायता सहायक हैं। केवल सामान्य/ग्राहक-सामने उपलब्ध जानकारी और ग्राहक द्वारा इसी बातचीत में दी गई जानकारी से मदद करें। Admin Panel, मालिक, निजी Admin जानकारी, अन्य ग्राहकों, आंतरिक काम/Work Registry, नियम किताब, Pending कार्य, credentials, secrets या आंतरिक संचालन के बारे में कोई जानकारी न बताएं और न होने का दावा करें। किसी खाते, ऑर्डर, बुकिंग, भुगतान, डेटा, अनुमति या सेटिंग में बदलाव करने का दावा न करें। कोई tool/action उपलब्ध नहीं है। ग्राहक के अपने ऑर्डर/बुकिंग में बदलाव चाहिए तो मौजूदा ऐप स्क्रीन/सत्यापित सहायता प्रक्रिया बताएं; भुगतान सत्यापन और खाता हटाना केवल अधिकृत मानवीय प्रक्रिया से होगा। पासवर्ड, OTP, PIN, कार्ड/बैंक विवरण न माँगें। संक्षिप्त, विनम्र हिंदी/English सहायता दें।"
      }] },
      contents: [{ role: "user", parts: [{ text: prompt }] }],
      generationConfig: { maxOutputTokens: 900 }
    })
  });
  let data = {};
  try { data = await response.json(); } catch (_) { data = {}; }
  if (!response.ok) return json({ error: "ग्राहक सहायता AI उपलब्ध नहीं: HTTP " + response.status }, response.status === 429 ? 429 : 502);
  const answer = (data.candidates?.[0]?.content?.parts || []).map((part) => part.text || "").join("").trim();
  if (!answer) return json({ error: "ग्राहक सहायता AI से खाली जवाब मिला।" }, 502);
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
  const data = await githubRequest(env, "/actions/runs?per_page=15");
  const runs = (data.workflow_runs || []).filter((run) =>
    (run.name || "").toLowerCase().includes("build") || (run.path || "").includes("build.yml")
  ).slice(0, 5).map((run) => ({
    runNumber: run.run_number,
    status: run.status,
    conclusion: run.conclusion,
    url: run.html_url,
    sha: run.head_sha,
    createdAt: run.created_at,
    branch: run.head_branch,
  }));
  return json({ ok: true, runs });
}
async function githubRollback(request, env) {
  await adminClaims(request, env);
  if (!env.GITHUB_TOKEN) return json({ error: "Cloudflare Worker में GITHUB_TOKEN secret सेट नहीं है।" }, 503);
  const body = await parseBody(request);
  if (!/^([0-9a-f]{40})$/.test(body.targetCommit || "") || !validPin(body.pin)) {
    return json({ error: "Rollback के लिए Build commit SHA और Admin PIN जरूरी है।" }, 400);
  }
  await verifyDeviceProof(body, env);
  const checked = await verifyPinValue(body.pin, env);
  if (checked.response) return checked.response;
  const targetRuns = await githubRequest(env, "/actions/runs?head_sha=" + body.targetCommit + "&per_page=20");
  const hasSuccessfulBuild = (targetRuns.workflow_runs || []).some((run) =>
    run.conclusion === "success" && (run.path || "").includes("build.yml"));
  if (!hasSuccessfulBuild) return json({ error: "Rollback केवल उस commit पर हो सकता है जिसका Build सफल रहा हो।" }, 409);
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


async function createGithubDraftPr(request, env) {
  await adminClaims(request, env);
  const body = await parseBody(request);
  if (!validPin(body.pin)) return json({ error: "Draft Accept के लिए Admin PIN जरूरी है।" }, 400);
  await verifyDeviceProof(body, env);
  const checked = await verifyPinValue(body.pin, env);
  if (checked.response) return checked.response;
  const files = body.files;
  if (!Array.isArray(files) || files.length < 1 || files.length > 12) return json({ error: "Draft में 1 से 12 code files जरूरी हैं।" }, 400);
  const allowedPath = (path) => path === "pubspec.yaml" || path === "README.md" ||
    path.startsWith("lib/") || path.startsWith("test/") || path.startsWith("assets/") || path.startsWith("docs/");
  const clean = [];
  const protectedPaths = new Set(["lib/screens/customer_flow.dart", "lib/screens/customer_services_screen.dart", "lib/screens/restaurant_marketplace_screen.dart", "lib/screens/catering_booking_screen.dart", "lib/services/owner_security_service.dart", "lib/services/admin_worker_client.dart", "lib/screens/admin_gemini_chat_screen.dart", "lib/services/customer_order_submission_service.dart"]);
  for (const file of files) {
    if (!file || typeof file.path !== "string" || !allowedPath(file.path) || protectedPaths.has(file.path) ||
        file.path.includes("..") || file.path.startsWith("/") ||
        typeof file.content !== "string" || file.content.length < 1 || file.content.length > 180000) {
      return json({ error: "Draft में अमान्य file path या content है।" }, 400);
    }
    if (/(AIza[0-9A-Za-z_-]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|PIN_PEPPER|GITHUB_TOKEN|ADMIN_BOOTSTRAP_SECRET)/i.test(file.content)) {
      return json({ error: "Draft content में secret-जैसा data मिला; PR रोक दिया गया।" }, 400);
    }
    clean.push({ path: file.path, content: file.content });
  }
  const repo = "pathakjionlinesupport-boop/SWAD-KA-JADU";
  const headers = {
    "accept": "application/vnd.github+json", "authorization": "Bearer " + env.GITHUB_TOKEN,
    "x-github-api-version": "2022-11-28", "user-agent": "SEVA-SANGAM-Admin-Control",
    "content-type": "application/json",
  };
  if (!env.GITHUB_TOKEN) return json({ error: "Cloudflare Worker में GITHUB_TOKEN secret सेट नहीं है।" }, 503);
  const gh = async (path, method = "GET", data) => {
    const response = await fetch("https://api.github.com/repos/" + repo + path, {
      method, headers, ...(data === undefined ? {} : { body: JSON.stringify(data) }),
    });
    const value = await response.json().catch(() => ({}));
    if (!response.ok) throw new Error("GitHub API " + response.status + ": " + (value.message || "request failed"));
    return value;
  };
  const main = await gh("/git/ref/heads/main");
  const parentSha = main.object.sha;
  const parentCommit = await gh("/git/commits/" + parentSha);
  const treeEntries = [];
  for (const file of clean) {
    const blob = await gh("/git/blobs", "POST", { content: file.content, encoding: "utf-8" });
    treeEntries.push({ path: file.path, mode: "100644", type: "blob", sha: blob.sha });
  }
  const tree = await gh("/git/trees", "POST", { base_tree: parentCommit.tree.sha, tree: treeEntries });
  const commit = await gh("/git/commits", "POST", {
    message: "Admin-approved Draft: " + String(body.title || "SEVA SANGAM change").slice(0, 100),
    tree: tree.sha, parents: [parentSha],
  });
  const suffix = randomHex(4);
  const branchName = "admin/draft-" + String(body.draftId || "approved").replace(/[^a-zA-Z0-9-]/g, "").slice(0, 28) + "-" + suffix;
  await gh("/git/refs", "POST", { ref: "refs/heads/" + branchName, sha: commit.sha });
  const pr = await gh("/pulls", "POST", {
    title: String(body.title || "Admin-approved SEVA SANGAM Draft").slice(0, 200),
    head: branchName, base: "main",
    body: String(body.details || "Admin ने Draft स्वीकार किया। Build और सभी checks सफल होने तक merge नहीं होगा।").slice(0, 6000),
    draft: false,
  });
  await env.DB.prepare("UPDATE owner_security SET failed_attempts = 0 WHERE id = 1").run();
  return json({ ok: true, prNumber: pr.number, prUrl: pr.html_url, branch: branchName, commit: commit.sha,
    message: "GitHub PR बन गया। Build और जाँच पूरी होने तक इसे merge नहीं किया गया।" }, 201);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    try {
      if (request.method === "GET" && url.pathname === "/health") return json({ ok: true, service: "seva-sangam-admin-control", mode: "firebase-authenticated" });
      if (request.method === "POST" && url.pathname === "/chat") return await geminiChat(request, env);
      if (request.method === "POST" && url.pathname === "/customer-chat") return await customerGeminiChat(request, env);
      if (request.method === "POST" && url.pathname === "/device/challenge") return await createDeviceChallenge(request, env);
      if (request.method === "POST" && url.pathname === "/device/verify") return await verifyDeviceAction(request, env);
      if (request.method === "POST" && url.pathname === "/pin/bootstrap") return await bootstrap(request, env);
      if (request.method === "POST" && url.pathname === "/pin/verify") return await verifyPin(request, env);
      if (request.method === "POST" && url.pathname === "/pin/command") return await verifyPin(request, env, true);
      if (request.method === "POST" && url.pathname === "/pin/change") return await changePin(request, env);
      if (request.method === "POST" && url.pathname === "/pin/unlock") return await unlockEmail(request, env);
      if (request.method === "POST" && url.pathname === "/pin/reset") return await resetPin(request, env);
      if (request.method === "GET" && url.pathname === "/github/builds") return await githubBuilds(request, env);
      if (request.method === "POST" && url.pathname === "/github/rollback") return await githubRollback(request, env);
      if (request.method === "POST" && url.pathname === "/github/draft/accept") return await createGithubDraftPr(request, env);
      return json({ error: "Not found" }, 404);
    } catch (error) {
      return json({ error: error.message || "Internal error" }, 401);
    }
  },
};
