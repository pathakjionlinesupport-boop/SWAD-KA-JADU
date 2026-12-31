# सात सेवाओं का End-to-End Test Plan

यह plan code-level automated checks और असली Android/Firebase test को अलग रखता है। Code tests passing होना real UPI transaction, GPS permission, push/update behavior या दो अलग users के बीच वास्तविक booking की पुष्टि नहीं है।

## 1. SWAD KA JADU — भोजन / Restaurant Marketplace

**Customer**
1. Signup/login करे; भोजन categories और उपलब्ध dish देखे।
2. Dish/cart में quantity और total जाँचे।
3. Haridwar delivery GPS permission दे; सही pin/पता verify करे।
4. मौजूदा UPI/QR flow से भुगतान करे और UTR दर्ज करके order submit करे।
5. My Orders में order/payment status देखे।

**Admin**
1. नया order और customer/location/items/total देखे।
2. UTR को bank/UPI app में manually verify करे।
3. Order accept/reject और status update करे।

**कहाँ अटक सकता है:** GPS permission/Haridwar boundary; menu empty या product unavailable; गलत cart total; network/Firestore rule; invalid/missing UTR; duplicate submit; Admin ने भुगतान verify न किया हो। UPI auto-verification नहीं है।

## 2. Ghar Seva — घर/दुकान की विशेष सेवा

**Customer:** service category चुनकर विवरण, तारीख और कार्य-स्थान दे; request submit करे; status देखे।

**Admin:** pending request देखे; approved workers और category/area मिलान करे; proposal review करे; provider/booking की पुष्टि करे।

**अटकाव:** category mismatch, कोई approved worker नहीं, location/date अधूरी, Admin app offline होने से listener-based matching देर से चलना, rules/index/network error।

## 3. Sanskar Seva — Pandit Booking

**Customer:** पूजा/हवन/कथा का प्रकार, तारीख, संपर्क और आयोजन स्थान देकर अनुरोध करे।

**Admin:** request और उपलब्ध Pandit/provider विवरण जाँचे; शुल्क/उपलब्धता स्पष्ट करे; ग्राहक से पुष्टि के बाद booking status update करे।

**अटकाव:** तारीख/स्थान/कार्यक्रम विवरण अधूरा, उपलब्ध Pandit नहीं, कीमत की पुष्टि बाकी, booking collection या rules mismatch। वास्तविक Pandit-provider और payment flow असली accounts से जाँचना होगा।

## 4. Vivah Sangam — विवाह परिचय

**Customer:** 18+ पात्रता के साथ वर/वधू प्रोफाइल भरे और submit करे; अपनी प्रोफाइल/स्थिति देखे।

**Admin:** प्रोफाइल review/approve करे; प्रस्ताव का संदर्भ जाँचे; दोनों पक्षों से अलग-अलग स्पष्ट सहमति verify करे; उसके बाद ही match स्वीकार करे।

**अटकाव:** आयु/अनिवार्य fields validation, profile pending/rejected, उपयुक्त candidate न होना, एक पक्ष की सहमति न मिलना। बिना दोनों पक्षों की सहमति संपर्क साझा नहीं होना चाहिए।

## 5. Daawat — Catering

**Customer:** event type/date/guest count/menu और आयोजन स्थान चुने; उपलब्ध payment/UTR flow के अनुसार अनुरोध भेजे; status देखे।

**Admin:** booking विवरण जाँचे; approved catering provider/proposal देखे; rate और availability confirm करे; ग्राहक को final status दे।

**अटकाव:** guest count/menu/location/date अधूरी, provider उपलब्ध नहीं, proposal stale, UTR verification pending, Admin offline।

## 6. Haridwar Yatra — यात्रा / वाहन / कमरा

**Customer:** यात्रा तारीख, pickup/drop या room requirement, यात्रियों/अन्य आवश्यक विवरण और स्थान भेजे; booking status देखे।

**Admin:** approved vehicle/room provider और उपलब्धता जाँचे; proposal approve करके booking से जोड़े या अस्वीकार करे।

**अटकाव:** route/date/room details अधूरी, provider type mismatch, provider approval हटना, booking पहले से pending न रहना, Admin review बाकी।

## 7. Rozgar Sangam — Worker Registration

**Customer/Provider:** नाम, मोबाइल, skill/category, अनुभव, service area और अपेक्षित दर देकर registration submit करे; status देखे।

**Admin:** identity/contact और skill details जाँचे; provider को approve/reject/pause करे; approved worker ही matching में eligible हो।

**अटकाव:** invalid mobile, कम skill description, category गलत, service area अधूरा, terms acceptance missing, Admin approval pending।

## इस branch में code से जाँचे जा सकने वाले checks

- Flutter analyzer और सभी automated unit/widget tests।
- Play listing / Privacy Policy / Data Safety docs की मौजूदगी और अपेक्षित text।
- Firestore rules में executable match declarations की गिनती और duplicate path audit।
- Proposal Reject code path में Firestore document delete call और rules में Admin-only delete permission।
- Existing UI widgets के लिए उपलब्ध automated widget tests।

## असली फोन / असली खातों पर बाकी tests

- Android 11/realme 7i पर fresh install, login persistence, GPS allow/deny, map pin और Haridwar boundary।
- दो अलग customer accounts तथा approved provider/Admin accounts के बीच सातों सेवाओं की live create/review/accept/reject/status journey।
- वास्तविक UPI payment, सही/गलत UTR, duplicate tap और bank-side verification।
- Proposal Reject के बाद Firestore console में document सचमुच अनुपस्थित होना और customer account से read असफल होना।
- Admin app बंद/फोन offline होने पर matching delay; reconnect पर recovery।
- Screenshots, update notification, app link, permission prompt और release APK/AAB installation।

**Pass criterion:** प्रत्येक flow को fresh test data पर Customer और Admin दोनों roles से पूरा करें; केवल screen खुलना या build pass होना end-to-end pass नहीं है।
