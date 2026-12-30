# SEVA SANGAM Admin Control — Cloudflare Free

यह Worker ऐप के Admin Chat के लिए सुरक्षित सर्वर आधार है। Firebase Spark और Cloudflare Free के बाहर कोई paid service, Firebase Blaze, billing या custom domain आवश्यक नहीं है।

## बिना domain के ईमेल सत्यापन

- गलत PIN की तीसरी कोशिश पर Worker Admin कमांड लॉक करता है और 10 मिनट के लिए एक बार उपयोग होने वाला unlock nonce बनाता है।
- ऐप Firebase Authentication के मौजूदा Email Link सिस्टम से Admin के उसी सत्यापित ईमेल पर sign-in link भेजता है।
- Firebase link के लिए project का मौजूदा `https://swad-ka-jadu.firebaseapp.com` domain इस्तेमाल होता है; नया domain खरीदना नहीं पड़ता।
- ऐप link को Firebase से verify कराता है और ID token के साथ nonce Worker को देता है।
- Worker Firebase token का signature, project audience, issuer, email_verified और Admin email जाँचता है। इसके बाद भी नया PIN बनाने से पहले ऐप device biometric prompt माँगता है।
- Firebase की Spark सीमा के अनुसार अधिकतम 5 Email Link ईमेल प्रतिदिन मानकर चलें। सीमा खत्म होने, नेटवर्क या Firebase error पर ऐप स्पष्ट error दिखाएगा; ईमेल भेजने का झूठा success नहीं दिखाएगा।
- Cloudflare Email Sending binding की जरूरत नहीं है; इसलिए verified sender domain की जरूरत भी नहीं।

## Free setup

1. https://dash.cloudflare.com/sign-up पर Free account बनाएँ। कोई payment method या billing चालू न करें।
2. Workers & Pages में नया Worker बनाएँ: `seva-sangam-admin-control`।
3. D1 Database बनाएँ: `seva-sangam-admin-control`।
4. `migrations/0001_owner_security.sql` चलाएँ।
5. `wrangler.toml` में D1 database ID भरें और Worker deploy करें।
6. Cloudflare Worker Secrets सेट करें:
   - `ADMIN_EMAIL` — वही Admin email जो Firebase में verified है।
   - `PIN_PEPPER` — लंबा, random secret; PIN नहीं।
   - `GEMINI_API_KEY` — Gemini Free Tier key।
   - `GITHUB_TOKEN` — repository contents:write, pull_requests:write और actions:write अधिकार वाला सीमित token।
7. Worker का `https://<worker-name>.<account-subdomain>.workers.dev` URL लें।
8. GitHub repository में Actions → Variables में `SEVA_ADMIN_WORKER_URL` बनाएँ और Worker URL दें। इसे Secret नहीं होना चाहिए; इसमें कोई credential नहीं है।
9. GitHub repository → Settings → Secrets and variables → Actions में ये Secrets बनाएँ:
   - `CLOUDFLARE_API_TOKEN` — Workers Scripts Edit और D1 Edit permissions वाला token।
   - `CLOUDFLARE_ACCOUNT_ID` — Cloudflare Account ID।
   - `D1_DATABASE_ID` — बनाए गए D1 database की ID।
   - `ADMIN_EMAIL` — Firebase में सत्यापित Admin Gmail।
   - `PIN_PEPPER` — मजबूत random secret।
   - `GEMINI_API_KEY` — Gemini Free Tier key।
   - `ADMIN_GITHUB_TOKEN` — इस repository के Contents: Read/Write, Pull requests: Read/Write और Actions: Read/Write अधिकार वाला सीमित token।
10. Actions → Deploy SEVA SANGAM Admin Worker → Run workflow चलाएँ। केवल Free-only पुष्टि चुनें।
11. Worker deploy होने के बाद उसका `workers.dev` URL लें और Settings → Secrets and variables → Actions → Variables में `SEVA_ADMIN_WORKER_URL` सेट करें।
12. नया APK Build होने के बाद Worker का health endpoint `/health` जाँचें।

## ऐप API

- `POST /chat` — Firebase verified Admin session के साथ बिना PIN सामान्य सवाल-जवाब।\n- `POST /device/challenge` और `/device/verify` — एक बार उपयोग होने वाला challenge और Android Keystore ECDSA signature की server-side जाँच।
- `POST /pin/bootstrap` — पहली बार PIN बनाना।
- `POST /pin/verify` — PIN सत्यापन और गलत प्रयासों की गिनती।
- `POST /pin/command` — PIN और ऐप biometric prompt के बाद कमांड अधिकृत करना।
- `POST /pin/change` — पुराना PIN + biometric prompt + नया PIN।
- `POST /pin/unlock` — Firebase Email Link से सत्यापित Admin token और unlock nonce।
- `POST /pin/reset` — ईमेल सत्यापन और biometric prompt के बाद नया PIN।
- `GET /github/builds` — main और Pull Request branches के हाल के Build status।
- `POST /github/draft/accept` — स्वीकृत code Draft को सीमित file allowlist के साथ GitHub PR में बदलना।
- `POST /github/rollback` — PIN + biometric के बाद पुराना Build commit restore workflow शुरू करना।

## सुरक्षा की सीमाएँ जिन्हें छिपाया नहीं जाएगा

- PIN केवल HMAC hash के रूप में D1 में रहता है; plain PIN ऐप इतिहास या चैट में नहीं भेजना चाहिए।
- Firebase ID token Worker पर verify होता है; केवल `email_verified=true` और configured Admin email स्वीकार होते हैं।
- Android ऐप P-256 signing key Android Keystore में बनाता है, hardware-backed secure storage न मिलने पर रुक जाता है, और `local_auth` fingerprint prompt के बाद challenge sign करता है। Worker ECDSA signature सत्यापित करता है।\n- Android Key Attestation certificate chain की remote जाँच अभी शामिल नहीं है; इसलिए Worker signature और registered key verify करता है, लेकिन tampered/rooted client से hardware provenance का पूर्ण remote प्रमाण नहीं लेता।
- GitHub PR/Build dispatch, Draft sync और rollback endpoints अभी अलग integration चरण में हैं; इन्हें तैयार/परीक्षित बताए बिना चालू नहीं मानना है।
- Cloudflare Worker deploy और Firebase Email Link end-to-end verification बिना वास्तविक account पर जाँचे हुए नहीं माने जाएँगे।

किसी भी चरण में paid plan, card या billing माँगा जाए तो रुकें। PIN, Gemini key, PIN_PEPPER या GitHub token चैट में न भेजें।
