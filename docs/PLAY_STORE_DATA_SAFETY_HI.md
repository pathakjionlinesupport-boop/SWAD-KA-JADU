# Google Play Data Safety — हिंदी तैयारी सूची

यह Play Console में भरने के लिए **तैयारी मसौदा** है, Google को जमा किया हुआ उत्तर नहीं। Release build, SDK व्यवहार, सभी enabled features और वास्तविक data flows से हर उत्तर मिलाकर ही Submit करें।

## 1. क्या ऐप कोई डेटा एकत्र करता है?
**हाँ।** खाता बनाने, ऑर्डर/बुकिंग, लोकेशन, सहायता और सेवा पंजीकरण के लिए ऐप जानकारी Firebase सेवाओं में भेजता है।

## 2. कौन-सी श्रेणियाँ चुननी पड़ सकती हैं?

| Play Console डेटा प्रकार | संभावित डेटा | उपयोग |
|---|---|---|
| Personal info | नाम, ईमेल, फोन नंबर, जन्मतिथि/आयु, लिंग, ग्राहक ID | खाता, ग्राहक पहचान, सेवा/बुकिंग संपर्क |
| Location | सटीक GPS और चुना हुआ पता/कार्यक्रम स्थान | डिलीवरी, सेवा क्षेत्र, यात्रा/कैटरिंग स्थान |
| Financial info | UTR/transaction reference, ऑर्डर कुल/भुगतान स्थिति; ऐप में दर्ज भुगतान विवरण | भुगतान मिलान और ऑर्डर स्थिति |
| Messages | ग्राहक सहायता चैट/संदेश | सहायता और जवाब तैयार करना; Gemini सहायता सक्रिय होने पर संदेश Google Gemini API को भेजा जा सकता है |
| Photos and videos | केवल तभी चुनें जब इस release में फोटो/स्क्रीनशॉट वास्तव में ऐप से सर्वर पर upload होते हों | पहले वास्तविक upload flow सत्यापित करें; केवल डिवाइस पर चुनी गई image को collected न बताएं |
| App activity | ऐप में किए गए ऑर्डर/बुकिंग/सेवा अनुरोध और उनकी स्थिति | सेवा उपलब्ध कराना और अनुरोध प्रबंधन |
| Other user-generated content | सेवा विवरण, कौशल, अनुभव, प्रोफाइल परिचय, विवाह परिचय, अनुरोध का टेक्स्ट | संबंधित सेवा/परिचय प्रक्रिया |

**महत्वपूर्ण:** भुगतान QR को scan करके बाहरी UPI ऐप में भुगतान करना अपने-आप यह नहीं बताता कि SWAD KA JADU को बैंक खाता/कार्ड नंबर मिलता है। ऐप में वास्तव में कौन-सा भुगतान डेटा दर्ज और सेव होता है, वही घोषित करें। UPI PIN/OTP कभी collect न बताएं।

## 3. क्या डेटा साझा किया जाता है?
- **Firebase Authentication / Cloud Firestore:** ऐप संचालन, खाता प्रमाणीकरण और रिकॉर्ड रखने के लिए Google की backend सेवाएँ।
- **Google Gemini API:** ग्राहक AI सहायता का उपयोग करे तो संदेश और आवश्यक बातचीत संदर्भ उत्तर बनाने के लिए भेजे जा सकते हैं।
- **अधिकृत Admin और संबंधित सेवा प्रदाता:** अनुरोध पूरा करने के लिए आवश्यक नाम/संपर्क/सेवा/स्थान/बुकिंग विवरण उपलब्ध हो सकते हैं।
- **OpenStreetMap map tiles:** नक्शा लोड करते समय IP/तकनीकी अनुरोध और map area सेवा तक जा सकता है। सटीक GPS pin को स्वतः OSM को user record के रूप में भेजा हुआ न मानें; release behavior verify करें।

Play Console में “shared” के उत्तर Google की SDK processing और third-party recipients के हिसाब से दें; केवल “हम बेचते नहीं” कहकर सभी sharing प्रश्नों का उत्तर “नहीं” न चुनें।

## 4. उद्देश्य (Purposes)
जहाँ लागू हो, चुनें:
- App functionality
- Account management
- Customer support
- Order / booking fulfilment
- Fraud prevention, security and compliance
- Personalisation केवल तभी, जब release build में वास्तव में लागू हो
- Analytics / advertising केवल तभी, जब कोई SDK/feature वास्तव में ऐसा करता हो

## 5. सुरक्षा और हटाने के सवाल
- डेटा transit में encrypted है? Firebase/HTTPS traffic और हर external endpoint की पुष्टि करें।
- क्या user data deletion request कर सकता है? हाँ—ऐप के बाहर उपलब्ध deletion page/email request; पहचान सत्यापन आवश्यक है। अनुरोध पूरा होने की प्रक्रिया और retention exceptions Privacy Policy में बताएं।
- क्या डेटा बेचा जाता है? व्यवसाय द्वारा बिक्री नहीं की जाती; third-party processor disclosure अलग से सही भरें।
- क्या बच्चों का डेटा target है? ऐप को बच्चों के लिए target न करें; वास्तविक target audience/content rating Play Console में सही घोषित करें।
- क्या precise location background में ली जाती है? नीति के अनुसार नहीं; foreground permission के समय ही। Manifest और runtime flow से सत्यापित करें।

## 6. Submit से पहले Admin checklist
1. Release AAB के merged manifest में सभी permissions देखें।
2. Firebase, Gemini, maps, crash/analytics और अन्य SDK dependencies की सूची बनाएँ।
3. एक fresh customer account से signup, food order, service request, chat, profile photo और deletion-request flow test करें।
4. Firestore में वास्तव में save होने वाले fields देखें; खासकर UTR, screenshot/photo और GPS।
5. Third-party services को भेजे जाने वाले fields/recipients की पुष्टि करें।
6. Privacy Policy और Data Safety के उत्तर एक-दूसरे से मेल खाएँ।
7. Play Console के final questions/labels release के समय दोबारा पढ़ें; UI बदल सकता है।

**यह दस्तावेज़ Google की ओर से प्रमाणित Data Safety declaration नहीं है।** अगर कोई flow code से स्पष्ट नहीं है या runtime पर सत्यापित नहीं हुआ है, अनुमान लगाकर “नहीं” न चुनें।
