# SEVA SANGAM — UI duplication audit

## हटाए/ठीक किए गए दोहराव

1. **पंडित बुकिंग** — `PanditBookingScreen` एक Scaffold/AppBar बनाता था और अंदर `_WorkBookingForm` दूसरा Scaffold/AppBar बनाता था। बाहरी wrapper हटाकर एक ही booking screen और एक ही सहायता आइकन रखा।
2. **ग्राहक सेटिंग्स** — AppBar का `CustomerChatAction` और “ग्राहक सहायता” ListTile एक ही सहायता स्क्रीन खोलते थे। AppBar वाला duplicate हटाया; सहायता ListTile बरकरार है।
3. **ग्राहक प्रोफाइल** — `ServiceBrandPoster(brand: 'seva')` स्थायी SEVA बैनर हटाया। प्रोफाइल का डेटा/फोटो/संपादन जस का तस है।
4. **ग्राहक सेवा सूची** — सात सेवा कार्डों के अंदर अलग-अलग बड़े `ServiceBrandPoster` और सरकारी योजना कार्ड का अतिरिक्त poster हटाया। यदि Admin ने एक published poster सक्रिय किया है तो वही एक banner दिखेगा; सात सेवा कार्ड और उनके navigation/उप-सेवा विकल्प बने रहेंगे।
5. **Admin Smart Chat Box** — चैट के अंदर Smart Draft Box का दूसरा shortcut हटाया; मुख्य Admin पैनल का top-level Smart Draft Box shortcut रखा।
6. **सरकारी योजना कार्ड** — “Official source” और “Apply” बटन बाहरी पेज खोलते थे। अब वे URL को clipboard में copy करते हैं; कार्ड ऐप से बाहर नहीं जाता।
7. **मौसम कार्ड** — Google Search launch हटाकर ऐप के अंदर Daily Weather content screen खोली।

## Admin panel के चार मुख्य प्रवेश

- Smart Chat Box
- Smart Draft Box
- Smart Order Box
- Manual Setting

Manual Setting के अंदर मौजूदा नियंत्रण/स्क्रीन रखे गए हैं; कोई admin कार्यक्षमता हटाई नहीं गई।

## संरक्षित सीमाएँ

- कोई स्क्रीन, सेवा, booking flow, order flow, payment flow, membership card या notification/update service हटाई नहीं गई।
- कोई source file delete नहीं की गई।
- Android package/applicationId, Firebase project, signing configuration या updater service में बदलाव नहीं किया गया।
- Version को `1.0.3+4` किया गया है। CI build workflow build number को GitHub run number से override करता है; इसलिए installed versionCode CI run number रहेगा।

## सत्यापन सीमा

यह सूची code review में मिले और ठीक किए गए ज्ञात दोहरावों को दर्ज करती है। वास्तविक हर device size, locale, login state और navigation route पर अंतिम दृश्य पुष्टि Build install करके करनी होगी।

## Manual Setting — 16 से 9 बॉक्स

पहले के 16 अलग-अलग प्रवेशों को अब 9 मुख्य बॉक्स में समूहित किया गया है। कोई मूल सेटिंग, स्क्रीन या काम हटाया नहीं गया:

1. **सेवा और संपर्क नियंत्रण** — केंद्रीय ऐप/संपर्क, सभी सेवाएँ ON/OFF और Food city controls; तीनों पुराने पूरे स्क्रीन अंदर से खुलते हैं।
2. **Provider और Product मंजूरी** — मौजूदा approval screen।
3. **पेमेंट और QR सेटिंग** — मौजूदा payment settings।
4. **ग्राहक जानकारी** — मौजूदा customer directory।
5. **सदस्यता कार्ड सेटिंग** — मौजूदा membership settings।
6. **Admin सुरक्षा** — मौजूदा biometric/authenticator/recovery screen।
7. **AI Provider** — वर्तमान Gemini Provider/model, Worker URL की configured स्थिति और वास्तविक AI connection check। API Key ऐप में नहीं रखी जाती; GitHub Actions Secret से deploy workflow Cloudflare Worker Secret में भेजता है।
8. **ऐप अपडेट जाँचें** — मौजूदा manual updater trigger।
9. **डायरी और मैन्युअल** — Intelligent Diary, Owner Manual और Work Registry के पूरे पुराने screens एक साझा प्रवेश के अंदर।

### केवल दोहरे रास्ते हटाए / स्थान बदला

- Manual Setting से विवाह/सेवा Matching का shortcut हटाया; स्क्रीन Smart Draft Box के दूसरे टैब में बनी है।
- Manual Setting से गाड़ी/कमरा/Catering Matching का shortcut हटाया; स्क्रीन Smart Draft Box के तीसरे टैब में बनी है।
- सरकारी स्कीम/नौकरी Request button और request status को Smart Draft Box के पहले टैब के ऊपर रखा। Request queue, Worker processing और Draft review/publish logic बरकरार हैं।
- Gemini Worker का पुराना केवल-जानकारी वाला खाली बॉक्स हटाकर AI Provider status/check screen रखी। Secret/key input ऐप में नहीं जोड़ा गया।

यह navigation regrouping है, feature removal नहीं। पुराने मूल screens और data/services को delete नहीं किया गया।
