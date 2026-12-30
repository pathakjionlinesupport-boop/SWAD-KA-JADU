const json = (data, status = 200) => new Response(JSON.stringify(data), {
  status, headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" },
});
const hex = (bytes) => [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, "0")).join("");
const randomHex = (size = 32) => hex(crypto.getRandomValues(new Uint8Array(size)));
async function hmac(value, secret) {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return hex(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(value)));
}
async function bootstrap(request, env) {
  const auth = request.headers.get("authorization") || "";
  if (!env.ADMIN_BOOTSTRAP_SECRET || auth !== "Bearer " + env.ADMIN_BOOTSTRAP_SECRET) return json({ error: "अनुमति नहीं।" }, 401);
  const existing = await env.DB.prepare("SELECT pin_hash FROM owner_security WHERE id = 1").first();
  if (existing?.pin_hash) return json({ error: "पहला PIN पहले ही सेट है; bootstrap बंद है।" }, 409);
  const body = await request.json();
  if (typeof body.pin !== "string" || !/^\d{6,}$/.test(body.pin)) return json({ error: "PIN कम-से-कम 6 अंक का होना चाहिए।" }, 400);
  const pinHash = await hmac(body.pin, env.PIN_PEPPER);
  await env.DB.prepare("UPDATE owner_security SET pin_hash = ?, failed_attempts = 0, locked = 0, reset_token_hash = NULL, reset_expires_at = NULL, reset_email_verified = 0 WHERE id = 1").bind(pinHash).run();
  return json({ ok: true, message: "PIN का HMAC hash सर्वर पर सेव हुआ; PIN स्वयं सेव नहीं हुआ।" });
}
async function sendLockAlert(env, token) {
  if (!env.EMAIL || !env.ADMIN_EMAIL || !env.ALERT_FROM || !env.RESET_BASE_URL) throw new Error("Cloudflare Email Sending, सत्यापित Admin पता और भेजने वाला पता सेट नहीं है।");
  const link = new URL("/pin/unlock", env.RESET_BASE_URL);
  link.searchParams.set("token", token);
  await env.EMAIL.send({
    from: env.ALERT_FROM, to: env.ADMIN_EMAIL,
    subject: "SEVA SANGAM: Admin command lock alert",
    text: "तीन गलत PIN प्रयासों के कारण Admin कमांड बंद हैं। यह सत्यापन लिंक 10 मिनट में समाप्त होगा: " + link.toString() + "\nPIN इस ईमेल में शामिल नहीं है।",
  });
}
async function verifyPin(request, env) {
  const body = await request.json();
  if (typeof body.pin !== "string" || !/^\d{6,}$/.test(body.pin)) return json({ error: "PIN गलत है।" }, 400);
  const row = await env.DB.prepare("SELECT pin_hash, locked FROM owner_security WHERE id = 1").first();
  if (!row || !row.pin_hash) return json({ error: "पहले Admin PIN सर्वर पर सेट करना होगा।" }, 409);
  if (row.locked === 1) return json({ error: "कमांड सिस्टम बंद है। Admin ईमेल सत्यापन और डिवाइस फिंगरप्रिंट जरूरी हैं।" }, 423);
  if (await hmac(body.pin, env.PIN_PEPPER) !== row.pin_hash) {
    const state = await env.DB.prepare("UPDATE owner_security SET failed_attempts = MIN(failed_attempts + 1, 3), locked = CASE WHEN failed_attempts + 1 >= 3 THEN 1 ELSE locked END WHERE id = 1 RETURNING failed_attempts, locked").first();
    if (state?.locked === 1) {
      const token = randomHex(32);
      const tokenHash = await hmac(token, env.PIN_PEPPER);
      await env.DB.prepare("UPDATE owner_security SET reset_token_hash = ?, reset_expires_at = ?, reset_email_verified = 0 WHERE id = 1").bind(tokenHash, Math.floor(Date.now() / 1000) + 600).run();
      try { await sendLockAlert(env, token); }
      catch (error) { return json({ locked: true, emailSent: false, error: "तीन गलत PIN के बाद सिस्टम बंद है, लेकिन Admin ईमेल नहीं भेजा जा सका: " + error.message }, 503); }
      return json({ locked: true, emailSent: true, message: "तीन गलत प्रयास। कमांड बंद; Admin को सत्यापन लिंक भेजा गया।" }, 423);
    }
    return json({ ok: false, attemptsRemaining: 3 - (state?.failed_attempts || 0) }, 401);
  }
  return json({ ok: true, message: "PIN सही है। संवेदनशील कार्रवाई से पहले डिवाइस-हस्ताक्षर भी आवश्यक है।" });
}
async function unlockEmail(request, env) {
  const token = new URL(request.url).searchParams.get("token") || "";
  const tokenHash = await hmac(token, env.PIN_PEPPER);
  const row = await env.DB.prepare("SELECT reset_token_hash, reset_expires_at FROM owner_security WHERE id = 1").first();
  if (!token || !row || row.reset_token_hash !== tokenHash || !row.reset_expires_at || row.reset_expires_at < Math.floor(Date.now() / 1000)) return new Response("यह सत्यापन लिंक गलत है या समाप्त हो चुका है।", { status: 410 });
  await env.DB.prepare("UPDATE owner_security SET reset_email_verified = 1 WHERE id = 1").run();
  return new Response("ईमेल सत्यापित हुआ। ऐप में फिंगरप्रिंट-बाउंड डिवाइस कुंजी से पुष्टि और नया PIN बनाना बाकी है। कमांड अभी बंद हैं।", { headers: { "content-type": "text/plain; charset=utf-8", "cache-control": "no-store" } });
}
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "GET" && url.pathname === "/health") return json({ ok: true, service: "seva-sangam-admin-control", mode: "not-connected-to-app" });
    if (request.method === "POST" && url.pathname === "/pin/bootstrap") return bootstrap(request, env);
    if (request.method === "POST" && url.pathname === "/pin/verify") return verifyPin(request, env);
    if (request.method === "GET" && url.pathname === "/pin/unlock") return unlockEmail(request, env);
    return json({ error: "Not found" }, 404);
  },
};
