# SEVA SANGAM Admin Control — Cloudflare Free

यह Worker अभी ढाँचा मात्र है; इसे Deploy या ऐप से जोड़ना बाकी है। ऐप में कोई Cloudflare URL या secret नहीं जोड़ा गया है।

## मुफ्त सीमा

- Workers Free: रोज़ 100,000 requests और हर invocation में 10 ms CPU सीमा।
- D1 Free: रोज़ 5 million rows read, 100,000 rows written और कुल 5 GB storage।
- Email Sending Free: केवल Cloudflare खाते में पहले से verified destination address पर। Admin Gmail को verify करना होगा। किसी भी ग्राहक के पते पर भेजना Free plan में उपलब्ध नहीं है।
- Firebase Blaze, Functions या भुगतान वाली सेवा इस परियोजना में नहीं जोड़ी गई है।

## Cloudflare खाता बनाना

1. https://dash.cloudflare.com/sign-up खोलें।
2. अपना ईमेल और पासवर्ड डालकर Free account बनाएँ।
3. ईमेल में आए लिंक से खाता सत्यापित करें।
4. Dashboard में Workers & Pages खोलें।
5. D1 SQL Database बनाएँ; नाम seva-sangam-admin-control रखें।
6. इस फ़ोल्डर की migrations/0001_owner_security.sql चलाएँ।
7. Email Service में sending domain जोड़ें और अपना Admin Gmail verified destination बनाएँ।
8. Worker बनाएँ; wrangler.toml में D1 database ID, verified Admin email और sender address भरें।
9. Cloudflare Worker Secrets में PIN_PEPPER, ADMIN_EMAIL, ADMIN_BOOTSTRAP_SECRET, GEMINI_API_KEY, GITHUB_TOKEN और RESET_BASE_URL रखें। असली मान GitHub या ऐप में न डालें।
10. wrangler deploy से Worker deploy करें। किसी भी secret को chat या source file में न लिखें।

## सुरक्षा की वर्तमान स्थिति

- पुराना hard-coded कमांड PIN ऐप से रद्द किया जा रहा है।
- Worker PIN का HMAC hash रखता है; plain PIN D1 में नहीं रखा जाता।
- तीन गलत प्रयास पर lockout होता है और Admin email alert भेजने की कोशिश होती है।
- Free Email Sending केवल verified Admin Gmail पर काम करेगा।
- Reset email link 10 मिनट में समाप्त होता है।
- महत्वपूर्ण अधूरा भाग: ईमेल लिंक के बाद नया PIN बनाने से पहले hardware-backed Android Keystore key से fingerprint-gated signature सत्यापन ऐप में जोड़ना बाकी है। Worker इस सुविधा के बिना लॉक को reset नहीं करता; वह fail-closed रहता है। इसलिए इसे production में चालू न करें।
- Gemini/GitHub secrets के लिए स्थान तैयार है, लेकिन app chat → Worker → Draft Box → GitHub PR → Build → approval → merge की पूरी workflow अभी integrate और test नहीं हुई है।

किसी भी कदम में card, billing या paid plan माँगा जाए तो आगे न बढ़ें। इस README के आधार पर Worker deploy न करें जब तक app-side device-key registration और end-to-end tests पूरे न हों।
