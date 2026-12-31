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

## Manual Setting — 10 मुख्य बॉक्स और खोज

Manual Setting को मालिक के नवीनतम निर्देश के अनुसार 10 मुख्य बॉक्स में समूहित किया गया है। ऊपर खोज से सभी 10 बॉक्स title, विवरण और keywords से खोजे जा सकते हैं।

1. **सेवा नियंत्रण** — मौजूदा सभी सेवा ON/OFF और Food city controls के पूरे screens; 7 सेवाओं के नाम/icon/subservice CRUD अभी शेष है।
2. **खाना** — मौजूदा Provider/Product approval screen के Products tab पर सीधा प्रवेश; पूर्ण product editor, photo upload और category CRUD अभी शेष है।
3. **Provider और मंजूरी** — मौजूदा multi-tab provider/worker/restaurant/product/vehicle/room/catering/marriage approval screen।
4. **ग्राहक और सदस्यता** — मौजूदा customer directory और membership card screens।
5. **सरकारी स्कीम, नौकरी और 500 विषय** — मौजूदा government request/status screen और 500-topic source/availability information screen; सभी विषयों का editable ON/OFF/content editor अभी शेष है।
6. **पोस्टर** — नया screen केवल existing `publishedPosters/current` record का active/hidden switch बदलता है; poster बनाना/बदलना इस screen में नहीं है।
7. **संपर्क और पेमेंट** — मौजूदा contact settings और payment/QR screens।
8. **कूड़ादान** — जाँच में साझा 30-दिन Trash/Restore/Undo नहीं मिला। इस increment में केवल gap/status screen है; कोई unsafe delete या fake restore नहीं जोड़ा गया।
9. **सुरक्षा** — मौजूदा PIN/fingerprint/biometric/Auth options screen।
10. **डायरी, मैन्युअल, AI, Update/Rollback** — मौजूदा Diary, Owner Manual, Work Registry, AI Provider, updater और Chat के rollback entry points।

### इस increment में स्पष्ट रूप से शेष

- हर entity के साथ unified ON/OFF, edit और delete controls।
- Universal Trash, relationship count, 30-day server-side purge, Restore and protected-record denylist.
- Seven-service city/subservice/name/icon management.
- Full food product/catalogue editor.
- All 500 topics editable and directly manageable from Chat.
- Direct Chat commands for service, subservice, city, category, product, topic, poster and scheme controls.
- Platform-wide runtime country/locale/currency/timezone config and module registry integration.
- New-record stable ID and future partition metadata rollout.

यह navigation increment है, पूरे Admin control platform की completion नहीं। कोई source file delete नहीं की गई।
