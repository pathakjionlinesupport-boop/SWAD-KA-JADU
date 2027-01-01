# SEVA SANGAM — Launch Readiness (Code Review Status)

**स्थिति दिनांक: 2026-12-28.** यह repository और उपलब्ध CI evidence का status है, live-device certification नहीं। प्रतिशत planning estimate है, Google Play approval या सभी real-world flows के pass होने का दावा नहीं।

## जाँच के लिए सुरक्षित कोड सुधार का ड्राफ्ट कार्ड
- **क्या सुधार है:** लॉन्च तैयारी दस्तावेज में जाँच और सत्यापन के लिए एक नया सुरक्षित ड्राफ्ट कार्ड जोड़ा गया है।
- **क्यों है:** इससे टीम को यह समझने में आसानी होगी कि कोड की गुणवत्ता और लॉन्च से पहले किन सुरक्षा और कार्यप्रवाह बिंदुओं की जाँच की जानी चाहिए।
- **किस खुली सुरक्षित फाइल में होगा:** यह सुधार केवल `docs/LAUNCH_READINESS_HI.md` फ़ाइल के भीतर किया गया है, जिससे किसी भी अन्य कार्यप्रवाह या सुरक्षा सेटिंग पर कोई प्रभाव नहीं पड़ता।

## पक्की product पहचान और क्रम
App का नाम **SEVA SANGAM** है। **Swad Ka Jadu केवल पहली service है**, App का नाम नहीं। सात services अलग-अलग और इसी क्रम में रहेंगी:
1. Swad Ka Jadu
2. Ghar Seva
3. Sanskar Seva
4. Vivah Sangam
5. Daawat
6. Haridwar Yatra
7. Rozgar Sangam

खाना सेवा केवल पूरे हरिद्वार में चालू है। अन्य स्थानों पर ग्राहक को “यह सेवा कुछ समय में आपके स्थान पर चालू होगी” दिखना चाहिए। शहर/service ON-OFF Admin के नियंत्रण में होना चाहिए。

## चालू / code में मौजूद (repository review)
- Firebase Authentication: Email/Password और Google sign-in dependencies/flows।
- Cloud Firestore data layer और security rules。
- Customer profiles और permanent customer ID allocation。
- Food catalogue, cart, order submission, GPS delivery location, UTR और payment proof submission。
- Existing UPI/QR payment flow; manual Admin verification (automatic bank verification नहीं)।
- Ghar Seva, Sanskar, Vivah, Daawat/Catering, Haridwar Yatra, Rozgar Sangam और My Bookings related screens/routes。
- Admin panel, service controls, provider approval, order/payment review。
- Existing Admin Draft Box: Draft create, Accept, Reject (local Draft deletion) और Another Option flow मौजूद हैं; Accept केवल allow-listed actions लागू करता है, हर प्रकार के code/UI/settings परिवर्तन नहीं。
- Customer chat/support अलग है और Gemini को customer-only policy के साथ call करता है; source manual में Admin tools अलग रखे गए हैं。
- Customer/Admin local security options, update service और privacy/account-deletion web pages。
- Play release APK/AAB build workflow; latest verified release before this correction: app-build-1456。

## काम का बँटवारा — वास्तविक code registry
Admin Work Registry (lib/screens/admin_work_registry_screen.dart) में अब ठीक दो expandable dropdown हैं: “Admin करेगा” और “Automatic होगा”। हर item के आगे “चालू” या “बाकी” तथा कुल गिनती और प्रतिशत दिखता है।
- कुल registry roadmap: **21 काम** — **16 चालू code paths (76.2%)** और **5 बाकी (23.8%)**。
- **Admin करेगा:** 15 काम — 12 चालू, 3 बाकी。
- **Automatic होगा:** 6 काम — 4 चालू, 2 बाकी。
- मौजूदा 16 business workflows का वास्तविक बँटवारा अभी भी **Automatic 4/16 = 25%** और **Admin 12/16 = 75%** है। यह 95% Intelligent / 5% Admin लक्ष्य नहीं है।
- पाँच बाकी काम: पूरे App के सभी screens/features का सामान्य बदलाव/हटाना/ON-OFF; सभी सात services के city-wise controls; हर accepted change का universal rollback; Admin app offline होने पर server-side matching; और 95% end-to-end automation。
- “चालू” का अर्थ संबंधित code path मौजूद है; सभी वास्तविक Customer/Admin flows का end-to-end परीक्षण पास होने का प्रमाण नहीं। Matching listeners के लिए Admin app online और signed-in होना अभी भी आवश्यक है।
- Payment, security, consent और final booking/match का अंतिम नियंत्रण Admin के पास रहेगा。

## बाकी / live verification जरूरी
1. **Brand correction:** PR #69 merged होकर Android label SWAD KA JADU कर गया था। इस correction PR में label SEVA SANGAM और मूल vector artwork वापस रखा जा रहा है। Merge के बाद main branch और Build से पुनः जाँच जरूरी।
2. **Real device release acceptance:** fresh install/update, Android 11, login persistence, camera, GPS allow/deny, map, background/resume。
3. **Food order E2E:** fresh customer → Haridwar GPS → menu/cart → existing UPI QR → real UTR/payment proof → Admin manual check → customer status。
4. **All 7 services E2E:** Customer + Admin + provider test accounts से create/review/approve/reject/status; हर service अलग रहे。
5. **Food city boundary:** पूरे हरिद्वार में food ON और बाहर future availability message; Admin city ON/OFF test。
6. **Vivah privacy:** 18+ validation, both-party consent and no contact disclosure without consent。
7. **Provider workflows:** worker/seller registration, approval, listing visibility and status transitions。
8. **Admin control registry:** दो dropdown, हर item का चालू/बाकी status, count और percentage अब लागू हैं। बाकी काम full app-wide controls, city-wise service controls, server-side matching और universal rollback हैं。
9. **95/5 execution reality:** existing Draft Box actions की allow-list से बाहर वाले global app controls, screens/code changes और irreversible actions अभी Intelligent द्वारा लागू नहीं किए जा सकते। Unsupported work के लिए draft/plan और exact blocker चाहिए。
10. **Account deletion:** request receipt, identity verification, actual deletion/anonymization, retention exceptions and all backend records。
11. **Data Safety:** merged AAB manifest, dependency tree, external endpoints and actual data recipients final audit。
12. **Play Console:** store listing/localization, 512×512 icon, 1024×500 feature graphic, 2–8 real screenshots, content rating, target audience, app access, Data Safety and review。
13. **Release operations:** Play internal test, install/update on target phone, production review and Google approval。
14. **Original brand assets:** owner-supplied icon 512×512 और banner 1024×500 मिलने और file capability उपलब्ध होने पर तैयार/अपलोड करना बाकी है। कोई substitute icon नहीं बनाना।

## अनुमानित प्रगति
| क्षेत्र | अनुमान |
|---|---:|
| Core app screens / service routes in code | 85% |
| Firebase/Auth/Firestore code and rules | 80% |
| Food order + existing payment code path | 75% |
| Admin/provider management code | 75% |
| Automated CI build checks | 90% |
| Real-device and real-account E2E | 25% |
| Play Store listing/content preparation (text only) | 90% |
| Play Console declarations and review | 10% |

**समग्र launch readiness estimate: 65% (अस्थायी engineering estimate)।** यह weighted planning estimate है, live certification नहीं। सबसे बड़े शेष जोखिम real-device/real-account E2E, final Data Safety verification, app-wide automation/control gaps और Play Console review हैं।

## Release रोकने की शर्तें
- कोई भी payment/UPI mismatch या duplicate order।
- GPS/permission flow से गलत delivery location।
- किसी service का customer-to-admin flow अधूरा या सातों services का क्रम/अलग पहचान गलत।
- भोजन सेवा हरिद्वार के बाहर चालू दिखना।
- विवाह परिचय में consent/privacy failure。
- Firestore rules से unauthorized data access。
- Data Safety और Privacy Policy में mismatch。
- Play Console की unresolved blocking error。

## Scope protection
Membership card को न छुएँ। कोई service न हटाएँ। Payment method न बदलें: भारत में मौजूदा UPI और विदेश में Admin द्वारा भरा जाने वाला PayPal ही रहे। कोई automatic payment न करें। Billing चालू न करें। Existing update mechanism, Firebase identifiers, security, hidden Admin entry और Draft Box न हटाएँ।