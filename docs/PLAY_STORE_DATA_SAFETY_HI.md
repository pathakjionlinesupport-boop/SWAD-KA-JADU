# SEVA SANGAM — Google Play Data Safety सत्यापन पत्रक

**स्थिति: मसौदा / code review आधारित। इसे Google Play Console में बिना अंतिम SDK और live-flow जाँच के जमा न करें।** नीचे के निष्कर्ष repository में उपलब्ध source code और dependencies पर आधारित हैं। Play Console के प्रश्नों के उत्तर app के पूरे release AAB, Android merged manifest, SDK व्यवहार और वास्तविक server flows देखकर अंतिम किए जाने चाहिए।

## 1. क्या ऐप डेटा एकत्र करता है?
**हाँ।** ऐप Firebase Authentication और Cloud Firestore के साथ खाता, प्रोफाइल, ऑर्डर और सेवा अनुरोधों का डेटा भेजता/सहेजता है। कुछ ग्राहक डेटा केवल डिवाइस में रहता है; उसे server-collected न बताएं।

## 2. डेटा प्रकार — source code में दिखने वाले flows

| Play Console श्रेणी | क्या शामिल हो सकता है | स्थिति / निर्देश |
|---|---|---|
| Personal info — Name | ग्राहक/प्रदाता/विक्रेता नाम | Firebase/Firestore रिकॉर्ड में उपयोग |
| Personal info — Email address | Firebase account email और order email | Authentication तथा रिकॉर्ड/संपर्क |
| Personal info — Phone number | ग्राहक, प्रदाता, विक्रेता संपर्क नंबर | प्रोफाइल, ऑर्डर और सेवा अनुरोध |
| Personal info — User IDs | Firebase UID और ग्राहक का स्थायी ID | account और रिकॉर्ड जोड़ने के लिए |
| Personal info — Other info | जन्मतिथि, लिंग, कौशल, अनुभव, प्रोफाइल परिचय, विवाह परिचय | जहाँ संबंधित प्रोफाइल/फॉर्म भरे जाते हैं |
| Location — Precise location | GPS latitude/longitude और चुना हुआ delivery/event/service स्थान | location permission और सेवा अनुरोध में; foreground flow |
| Location — Approximate location | coarse permission भी manifest में है | release में वास्तविक उपयोग/SDK व्यवहार की पुष्टि करें |
| Financial info — Purchase history | ऑर्डर items, मात्रा, कुल राशि और booking/payment status | order fulfilment |
| Financial info — Other financial info | UTR/transaction reference and submitted payment proof metadata | जहाँ ग्राहक ये विवरण दर्ज/सेव करता है |
| Photos and videos — Photos | भोजन ऑर्डर जमा करने के लिए चुना गया JPG/PNG/WEBP भुगतान screenshot (अधिकतम 650 KB) Firestore order के paymentProof record में भेजा जाता है | **Collected**; image proof के रूप में |
| Messages — Other in-app messages | ग्राहक द्वारा AI सहायता में भेजा गया prompt और chat history | Gemini API को HTTPS request में भेजा जाता है, यदि ग्राहक chat उपयोग करे |
| App activity — App interactions | order, booking, service request, profile/registration और status records | Firestore में संबंधित सुविधा के लिए |
| Other user-generated content | ग्राहक के अनुरोध, catering विवरण, worker skills, seller product descriptions, marriage profile text | form के अनुसार Firestore में |

### जिन्हें इस code review में server collection नहीं माना गया
- ग्राहक की camera profile photo: उपलब्ध widget इसे app-private device storage और secure storage path में रखता है; इस code path में upload नहीं दिखा। यदि कोई अन्य profile/photo upload path release में सक्रिय हो, उसे अलग से शामिल करें।
- Cart preview: local secure storage में persist होता है; final order submit होने पर order items Firestore में जाते हैं।
- UPI PIN, bank password और OTP: इस app code path में इन्हें collect करने का कोई field/flow नहीं दिखा। इन्हें collected घोषित न करें; ग्राहक से कभी न माँगें।

## 3. क्या डेटा third parties / अन्य recipients को भेजा जाता है?
**सभी recipients की final सूची अभी प्रमाणित नहीं है।** Source code में ये recipients/services स्पष्ट हैं:
1. **Google Firebase Authentication और Cloud Firestore:** account और app records के backend processors।
2. **Google Gemini API (generativelanguage.googleapis.com):** AI सहायता का उपयोग करने पर prompt और chat history भेजी जाती है। API key app की secure storage से पढ़ी जाती है।
3. **Authorized Admin:** orders, UTR/payment proof, profiles और service requests को review करने के लिए।
4. **संबंधित service provider / seller:** अनुरोध पूरा करने के लिए आवश्यक संपर्क, स्थान और काम/ऑर्डर विवरण Admin द्वारा साझा हो सकते हैं। वास्तविक sharing workflow और recipients की पुष्टि करें।
5. **Map/geocoding/tile services:** map/geocoding सुविधा इस्तेमाल करने पर network request, IP और map area/coordinates service provider तक पहुँच सकते हैं। final SDK/network trace से पुष्टि करें।

Play Console में “shared” का निर्णय Google की वर्तमान परिभाषा और प्रत्येक SDK/service की भूमिका के अनुसार करें। Firebase/Google को केवल Google का नाम देखकर न तो स्वतः “shared” से बाहर रखें, न बिना जाँच सभी को “shared” चुनें। Gemini API को prompt भेजना स्पष्ट external transmission है।

## 4. उद्देश्य (Purpose) कैसे चुनें
जहाँ संबंधित data type लागू हो:
- **App functionality:** sign-in, account, order, booking, map, profile और सेवा अनुरोध।
- **Account management:** Firebase account, ग्राहक ID और login।
- **Customer support:** सहायता संदेश और customer contact।
- **Order fulfilment:** order items, delivery location, UTR/payment proof।
- **Fraud prevention, security and compliance:** verified email, request validation, Admin review और सुरक्षा रिकॉर्ड।
- **Personalization:** केवल उस data type के लिए चुनें जहाँ release build वास्तव में personalized content देता हो।
- **Analytics / Advertising:** repository की pubspec सूची में Analytics/Ads SDK सीधे घोषित नहीं दिखे; लेकिन final Gradle dependency tree और merged manifest जाँचे बिना “नहीं” की अंतिम घोषणा न करें।

## 5. Play Console के Yes/No प्रश्न — अभी क्या सुरक्षित रूप से कहा जा सकता है?

| प्रश्न | अभी का उत्तर |
|---|---|
| क्या app data collect करता है? | **हाँ** |
| क्या account बनाने/चलाने के लिए data आवश्यक है? | **हाँ**, account fields आवश्यक; कुछ optional profiles/features अलग हैं |
| क्या कुछ data optional है? | **हाँ**, जैसे AI chat, optional profile/service details और कुछ location flows; food order में GPS जरूरी है |
| क्या data transit में encrypted है? | Firebase/Gemini HTTPS code paths दिखते हैं; **पूरे AAB के हर endpoint के लिए final network/SDK verification बाकी** |
| क्या users data deletion request कर सकते हैं? | **हाँ, request route प्रकाशित है**; deletion completion, retention exceptions और backend cleanup को end-to-end verify करें |
| क्या app data बेचता है? | Business द्वारा sale का कोई code path नहीं मिला; Play Console की exact definition और processors/recipients फिर भी जाँचें |
| क्या app बच्चों को target करता है? | App को बच्चों के लिए target न करें; target audience declaration owner को वास्तविक audience के अनुसार भरनी है |
| क्या precise location background में collect होती है? | उपलब्ध manifest/service में background location permission नहीं दिखती; foreground flow है। Final merged manifest/SDK audit से पुष्टि करें |
| क्या independent security review हुआ है? | इस repository evidence से प्रमाणित नहीं; ऐसा दावा न करें |
| क्या all data deletion automatically complete होती है? | प्रमाणित नहीं; केवल deletion request URL मौजूद होना पूर्ण deletion का प्रमाण नहीं है |

## 6. अंतिम submission से पहले अनिवार्य जाँच
1. Release AAB के merged manifest और Gradle dependency tree से सभी Firebase/Google/Maps/अन्य SDKs की सूची निकालें।
2. सभी Firestore writes में personal info, location, payment, image proof, marriage और worker profile fields की सूची मिलाएँ।
3. Fresh customer account से signup, food order, payment screenshot/UTR, AI chat, service request, profile photo, location और deletion request जाँचें।
4. Gemini request payload और map/geocoding network destinations verify करें।
5. Admin और providers को कौन-से fields दिखते हैं, role-by-role जाँचें।
6. Privacy Policy, Data Safety और Play Store listing में एक जैसी जानकारी रखें।
7. यदि कोई उत्तर code या live test से साबित नहीं है, तो अनुमान लगाकर “No” न चुनें; release submission रोककर जाँच पूरी करें।

**यह Google द्वारा प्रमाणित declaration नहीं है। यह code review से तैयार की गई ईमानदार worksheet है।**
