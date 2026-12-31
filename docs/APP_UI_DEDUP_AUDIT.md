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
