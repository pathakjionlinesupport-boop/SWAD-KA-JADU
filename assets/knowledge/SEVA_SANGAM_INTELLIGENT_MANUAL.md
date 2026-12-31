# SEVA SANGAM — Smart Manual Guide

## उद्देश्य और वर्तमान प्लेटफॉर्म नियम
SEVA SANGAM विश्वभर के ग्राहकों के लिए बनाया जा रहा है। ग्राहक देश चुन सकता है, देश के अनुसार मुद्रा दिखाई जाएगी, शहर वह स्वयं चुन/लिख सकता है और भाषा हिंदी या English चुन सकता है। सेवा की वास्तविक उपलब्धता Admin द्वारा देश और शहर के अनुसार चालू होने पर ही मानी जाएगी। अभी भुगतान केवल भारत में UPI से है। विदेश से आया अनुरोध भुगतान के बिना enquiry के रूप में Order Box तक पहुँचना चाहिए। यह गाइड केवल उन्हीं controls को उपलब्ध बताती है जो ऐप के वर्तमान संस्करण में सचमुच जुड़े हैं; कोई अनुपलब्ध विकल्प मौजूद होने का दावा न करें।

## सात अलग सेवा मॉड्यूल
1. Swad Ka Jadu — भोजन।
2. Ghar Seva — घर/दुकान के काम।
3. Sanskar Seva — धार्मिक और संस्कार सेवाएँ।
4. Vivah Sangam — विवाह परिचय।
5. Daawat — Catering, Tiffin, Bhandara और आयोजन भोजन।
6. Haridwar Yatra — वाहन और ठहराव।
7. Rozgar Sangam — कामगार और रोजगार।

प्रत्येक सेवा की अपनी पहचान, उप-सेवा और उपलब्धता होनी चाहिए। साझा ग्राहक UID और platform infrastructure साझा हो सकते हैं, लेकिन सेवा का business data दूसरे सेवा मॉड्यूल में न मिलाएँ।

## देश, शहर, भाषा और मुद्रा चुनना
**ग्राहक का तरीका**
1. पहली Welcome स्क्रीन पर हिंदी या English चुनें।
2. “अपना देश और शहर चुनें” दबाएँ।
3. देश खोजकर चुनें। देश की ISO code और उपलब्ध मुद्रा कोड दिखेगा।
4. अपना शहर लिखें।
5. आगे बढ़ें। चयन सुरक्षित रहेगा।

**महत्वपूर्ण:** शहर का नाम ग्राहक द्वारा दिया गया स्थान है; इससे सेवा अपने-आप चालू नहीं होती। यदि चुने गए देश/शहर में सेवा उपलब्ध नहीं है तो ग्राहक को अनुरोध भेजने/उपलब्धता पूछने का स्पष्ट विकल्प चाहिए। UPI भुगतान केवल भारत के लिए है; विदेशी ग्राहक से UPI/UTR/स्क्रीनशॉट न माँगें।

## Smart Chat Box — वर्तमान में समर्थित कमांड
Chat केवल सत्यापित Admin session और सुरक्षा जाँच के बाद काम करता है। कमांड स्पष्ट, एक काम की और exact record पहचान वाली लिखें। अस्पष्ट कमांड पर कोई live बदलाव नहीं होना चाहिए।

**वर्तमान समर्थित action प्रकार**
- उत्पाद बदलना: “Product ID SKJ-PRD-000001 की कीमत 150 कर दो और उपलब्धता चालू रखो।” (सिर्फ वही product ID जो कैटलॉग में मौजूद हो।)
- Category दिखाना/छिपाना: “breakfast कैटेगरी ग्राहक स्क्रीन पर छिपाओ।” कम-से-कम एक कैटेगरी दिखती रहनी चाहिए।
- संपर्क सेटिंग: “ग्राहक संपर्क में WhatsApp दिखाना बंद करो।” केवल अनुमत contact fields।
- Poster प्रकाशित करना: “service theme का Poster बनाकर प्रकाशित करो।” केवल स्वीकृत सीमित title/headline/message/theme fields।

नौकरी और सरकारी योजना खोज, विवाह/वाहन matching जैसे काम जहाँ मौजूदा flow Draft बनाता है, वे Draft Box में जाते हैं। Admin Accept के बिना कोई प्रस्ताव मंजूर या प्रकाशित नहीं होता। Chat से payment, UPI/बैंक, PIN, biometric, ग्राहक की निजी जानकारी, booking की अंतिम पुष्टि या account deletion नहीं करें।

**अभी Chat में सीधे उपलब्ध नहीं माने जाएँ:** सभी सेवा/उप-सेवा/देश/शहर नियंत्रण, सभी 500 विषयों का संपादन, पूर्ण category/product photo editor और Trash restore। इनके लिए जब तक नया validated action लागू न हो, Manual या Admin निर्णय का उपयोग करें।

## Manual Setting — 10 मुख्य बॉक्स
1. **सेवा नियंत्रण:** वर्तमान में service ON/OFF और Food city control के मौजूदा screens खोलें। नई उप-सेवा, नाम/आइकॉन और सभी देशों के city rules का पूर्ण editor तभी उपयोग करें जब वह स्क्रीन में दिखाई दे।
2. **खाना:** मौजूदा Products tab उत्पाद approval/सूची खोलता है। यदि Add/Edit/Photo/Discount का नियंत्रण स्क्रीन पर न हो तो Chat से केवल समर्थित text/price/availability/category/discount बदलाव करें; अनुपलब्ध photo upload का दावा न करें।
3. **Provider और मंजूरी:** Provider tabs में आवेदन देखें; सत्यापन के बाद ही approve/pause करें। अस्वीकृति status है; Provider record को hard-delete न करें।
4. **ग्राहक और सदस्यता:** ग्राहक रिकॉर्ड और Membership कार्ड देखें। ग्राहक रिकॉर्ड को delete नहीं करना है; जरूरत पर उपलब्ध reversible status/hide विकल्प ही उपयोग करें।
5. **सरकारी स्कीम, नौकरी और 500 विषय:** स्कीम request/status और topic source जानकारी देखें। कोई स्कीम ग्राहक को दिखाने से पहले source और eligibility जाँचें। विषय का editable ON/OFF या सामग्री editor उपलब्ध न हो तो source screen को editor न समझें।
6. **पोस्टर:** प्रकाशित Poster दिखाएँ/छिपाएँ। यह Poster बनाने या पुराने Poster को हटाने का नियंत्रण नहीं है।
7. **संपर्क और पेमेंट:** फोन/WhatsApp contact screen और payment/QR screen अलग हैं। UPI/बैंक बदलाव Chat से नहीं; Admin स्वयं सत्यापित करके करे।
8. **कूड़ादान:** Delete से पहले record type, linked records की संख्या और restore समय जाँचें। Order, payment proof, customer record और Intelligent Diary को permanent delete नहीं करना है। यदि Trash/Restore action उपलब्ध न हो तो Delete न करें।
9. **सुरक्षा:** PIN, fingerprint/biometric और recovery विकल्प। सुरक्षा को OFF करके Chat action चलाने का रास्ता न बनाएँ।
10. **डायरी, मैन्युअल, AI, Update/Rollback:** Diary में हर प्रशासनिक बदलाव दर्ज हो। AI Provider केवल मौजूदा model/provider की स्थिति बताता है। Update जाँच मौजूदा in-app updater से होती है; APK ZIP से install नहीं करना है।

## Draft Box — Accept, Reject और दूसरा विकल्प
- Draft बनना live बदलाव नहीं है।
- Accept पर केवल allow-listed और verified action लागू होता है; unsupported action पर कोई बदलाव नहीं होना चाहिए।
- दूसरा विकल्प उसी विषय पर नया Draft बनाता है।
- Reject चुने हुए प्रस्ताव को स्थायी रूप से हटाता है; उसे Trash में नहीं भेजा जाता और Restore रिकॉर्ड नहीं बनता। यह कार्रवाई केवल सत्यापित Admin कर सकता है।
- Matching और Government Draft के Accept/Reject में source record, linked data और audit entry सुरक्षित रहें।
- Admin की मंजूरी से पहले ग्राहक संपर्क साझा न करें और booking को confirmed न करें।

## Delete, Trash, Restore और सुरक्षा
**सुरक्षित सूची:** Orders, payment screenshots/proofs, customer profiles/records और Intelligent Diary को permanent delete नहीं करना है। इन्हें केवल hide/disable/closed state में रखना है।

**आम रिकॉर्ड:** Delete से पहले पुष्टि लें, linked records की संख्या और प्रभाव दिखाएँ, एक समय में एक रिकॉर्ड Trash में भेजें, deletion/restore की Diary entry लिखें। Trash में भेजे record का snapshot और original identity सुरक्षित रहे। 30 दिन बाद server-side expiry से permanent purge होना चाहिए; केवल फोन पर app खुलने पर चलने वाला timer पर्याप्त नहीं है।

**जरूरी/संवेदनशील रिकॉर्ड:** Trash में भेजने से पहले owner PIN और device fingerprint/biometric की दोबारा पुष्टि आवश्यक हो। Biometric unavailable या failed होने पर action रोकें; सुरक्षा को bypass न करें।

**Restore:** Trash में record चुनें, source collection और ID दिखाएँ, restore confirmation लें, record वापस उसी source identity पर रखें और Diary में Restore लिखें। Duplicate ID या existing record conflict हो तो overwrite न करें; action रोककर Admin को बताएँ।

## Order Box — देश और भुगतान
विदेश से आया order/booking request भी customer के चुने country/city और service ID के साथ Order Box में पहुँचना चाहिए। भारत के orders में UPI payment verification अलग से हो सकती है। भारत के बाहर UPI payment step नहीं दिखाना; request को enquiry/pending quote के रूप में रखें। Admin को currency code सहित amount दिखाएँ। पुराने orders और payment proof को migrate या delete न करें।

## IDs और डेटा अलगाव
- Firebase Auth UID ग्राहक की स्थायी पहचान है; इसे बदलना/फिर से बनाना नहीं।
- Provider, product, order और booking के नए records को immutable unique ID दें।
- हर record में service key, country code और city identifier जैसे partition metadata रखें।
- पुराने IDs को bulk में बदलने से पहले backup, duplicate scan, reference mapping, migration test और rollback आवश्यक है।
- Display name, city label या phone number को database ID न बनाएँ।

## Diary में क्या दर्ज होगा
हर create/update/enable/disable/Trash/Restore/Purge/approval/failed action में actor, action, record type, record ID, timestamp, reason, outcome और safe linked-count दर्ज हो। PIN, fingerprint template, API key, auth token, payment screenshot या अनावश्यक ग्राहक निजी जानकारी Diary में न लिखें।

## नई सुविधा जोड़ने पर Guide अपडेट नियम
नई screen, Chat action, data collection, approval path या deletion behavior जोड़ने वाला code change इसी bundled guide में संबंधित heading/steps को भी बदले। Automated test जाँचे कि guide asset bundle में है और Manual Setting से खुलती है। किसी capability को “उपलब्ध” तभी लिखें जब उसका UI, service, Firestore rule और verification path मौजूद हों।

## 95% Intelligent / 5% Admin operating model
रोज़मर्रा की खोज, छँटाई, मिलान, अनुवाद, रिपोर्ट और सुझावों का लक्ष्य 95% Intelligent automation है। Admin का 5% काम अंतिम सत्यापन, संवेदनशील निर्णय और स्वीकृति है। यह लक्ष्य है, किसी अनुपलब्ध automation के चालू होने का दावा नहीं। AI कभी स्वयं live बदलाव लागू नहीं करेगा।

## Draft Box contract
- हर नया AI प्रस्ताव पहले Draft Box में आएगा; Chat Box में Draft को live बदलाव की तरह न दिखाएँ।
- Accept केवल allow-listed, सत्यापित और Admin-अधिकृत कार्रवाई लागू करेगा।
- दूसरा विकल्प उसी विषय पर नया Draft बनाएगा।
- Reject प्रस्ताव को स्थायी रूप से हटाता है; rejected proposal को Trash/Restore में नहीं रखा जाएगा।
- Admin approval के बिना provider assignment, booking confirmation, payment verification या publication नहीं होगा।

## Intelligent readiness protocol
किसी काम को तैयार बताने से पहले संबंधित UI, service, data path, Firestore permission और validation कोड का मिलान करें। कोई आवश्यक हिस्सा अनुपस्थित हो, डेटा अधूरा हो या सुरक्षा सत्यापन विफल हो तो कार्रवाई रोकें और कारण बताएँ।

### I AM READY
यह स्थिति तभी लिखें जब सभी आवश्यक जाँच पूरी हों, डेटा/रिकॉर्ड पहचान सत्यापित हो और प्रस्तावित कार्रवाई मौजूदा allow-list तथा Admin approval नियमों के भीतर हो।

### BLOCKED
कोई जाँच, स्रोत, permission, linked record या सुरक्षा पुष्टि अनुपस्थित/विफल हो तो स्थिति BLOCKED रखें। अनुमान से कार्रवाई न करें और सुरक्षा bypass न करें।

## Where data is stored
- Login identity और स्थायी customer identity Firebase Authentication के UID से जुड़ी रहती है।
- App के business records और Admin-managed collections Firebase Cloud Firestore में रहते हैं; collection और record ID को बिना migration योजना के न बदलें।
- UPI payment proof/screenshot का मौजूदा storage Firestore में है। इसे सामान्य Trash/Purge या proposal Reject के साथ न हटाएँ।
- Owner PIN, biometric template, API key और authentication token को Diary/manual में कभी न लिखें।
- डेटा के वास्तविक स्थान की पुष्टि संबंधित service और Firebase configuration से करें; केवल UI label देखकर storage का दावा न करें।
