/**
 * SWAD KA JADU - authenticated image generation Worker.
 * Requires a Workers AI binding named AI and Firebase ID tokens from
 * the swad-ka-jadu Firebase project.
 */
const MODEL = "@cf/black-forest-labs/flux-1-schnell";
const FIREBASE_PROJECT_ID = "swad-ka-jadu";
const ISSUER = `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`;
const JWKS_URL = "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";
let cachedKeys = null;
let keysFetchedAt = 0;

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" },
  });
}

function decodeBase64Url(value) {
  const normalized = value.replace(/-/g, "+").replace(/_/g, "/");
  const padded = normalized + "=".repeat((4 - normalized.length % 4) % 4);
  return Uint8Array.from(atob(padded), (c) => c.charCodeAt(0));
}

async function getKeys() {
  if (cachedKeys && Date.now() - keysFetchedAt < 60 * 60 * 1000) return cachedKeys;
  const response = await fetch(JWKS_URL, { cf: { cacheTtl: 3600, cacheEverything: true } });
  if (!response.ok) throw new Error("Firebase public keys unavailable");
  cachedKeys = await response.json();
  keysFetchedAt = Date.now();
  return cachedKeys;
}

async function verifyFirebaseToken(token) {
  const parts = token.split(".");
  if (parts.length !== 3) return false;
  let header, claims;
  try {
    header = JSON.parse(new TextDecoder().decode(decodeBase64Url(parts[0])));
    claims = JSON.parse(new TextDecoder().decode(decodeBase64Url(parts[1])));
  } catch (_) { return false; }
  if (header.alg !== "RS256" || !header.kid) return false;
  const now = Math.floor(Date.now() / 1000);
  if (claims.aud !== FIREBASE_PROJECT_ID || claims.iss !== ISSUER ||
      typeof claims.sub !== "string" || !claims.sub ||
      !Number.isFinite(claims.exp) || claims.exp <= now ||
      !Number.isFinite(claims.iat) || claims.iat > now + 300) return false;
  const keys = await getKeys();
  const jwk = keys.keys?.find((key) => key.kid === header.kid && key.alg === "RS256");
  if (!jwk) return false;
  const publicKey = await crypto.subtle.importKey(
    "jwk", jwk, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["verify"]
  );
  return crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5", publicKey, decodeBase64Url(parts[2]),
    new TextEncoder().encode(parts[0] + "." + parts[1])
  );
}

function corsHeaders(request) {
  const origin = request.headers.get("Origin") || "";
  const allowed = origin === "https://swad-ka-jadu.web.app" ||
    origin === "https://swad-ka-jadu.firebaseapp.com";
  return {
    "access-control-allow-origin": allowed ? origin : "null",
    "access-control-allow-methods": "POST, OPTIONS",
    "access-control-allow-headers": "Authorization, Content-Type",
    "vary": "Origin",
  };
}

export default {
  async fetch(request, env) {
    const cors = corsHeaders(request);
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
    if (request.method !== "POST") return json({ error: "Method not allowed" }, 405);

    const auth = request.headers.get("Authorization") || "";
    if (!auth.startsWith("Bearer ")) return json({ error: "Authentication required" }, 401);
    try {
      if (!(await verifyFirebaseToken(auth.slice(7)))) return json({ error: "Invalid authentication" }, 401);
    } catch (_) {
      return json({ error: "Authentication verification unavailable" }, 503);
    }

    let body;
    try { body = await request.json(); } catch (_) { return json({ error: "Invalid JSON" }, 400); }
    const prompt = typeof body.prompt === "string" ? body.prompt.trim() : "";
    if (!prompt || prompt.length > 1800) return json({ error: "Prompt must be 1-1800 characters" }, 400);

    try {
      const result = await env.AI.run(MODEL, { prompt, steps: 4 });
      if (!result || typeof result.image !== "string") return json({ error: "Image generation returned no image" }, 502);
      return json({ image: result.image, mimeType: "image/jpeg", model: MODEL });
    } catch (error) {
      return json({ error: "Image generation failed", detail: String(error).slice(0, 240) }, 502);
    }
  },
};
