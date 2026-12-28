# SWAD KA JADU — Launch Readiness (Code Review Status)

**स्थिति दिनांक: 2026-12-28.** यह repository और उपलब्ध CI evidence का status है, live-device certification नहीं। प्रतिशत planning estimate है, Google Play approval या सभी real-world flows के pass होने का दावा नहीं।

## चालू / code में मौजूद
- Firebase Authentication: Email/Password और Google sign-in dependencies/flows।
- Cloud Firestore data layer और security rules।
- Customer profiles और permanent customer ID allocation।
- Food catalogue, cart, order submission, GPS delivery location, UTR और payment proof submission।
- Existing UPI/QR payment flow; manual Admin verification (automatic bank verification नहीं)।
- Ghar Seva, Sanskar, Vivah, Daawat/Catering, Haridwar Yatra, Rozgar Sangam और My Bookings related screens/routes।
- Admin panel, service controls, provider approval, order/payment review।
- Customer/Admin local security options, update service और privacy/account-deletion web pages।
- Play release APK/AAB build workflow; latest previously verified release app-build-1456।

## बाकी / live verification जरूरी
1. **Real device release acceptance:** fresh install/update, Android 11, login persistence, camera, GPS allow/deny, map, background/resume।
2. **Food order E2E:** fresh customer → Haridwar GPS → menu/cart → existing UPI QR → real UTR/payment proof → Admin manual check → customer status।
3. **All 7 services E2E:** Customer + Admin + provider test accounts से create/review/approve/reject/status।
4. **Vivah privacy:** 18+ validation, both-party consent and no contact disclosure without consent।
5. **Provider workflows:** worker/seller registration, approval, listing visibility and status transitions।
6. **Account deletion:** request receipt, identity verification, actual deletion/anonymization, retention exceptions and all backend records.
7. **Data Safety:** merged AAB manifest, dependency tree, external endpoints and actual data recipients final audit।
8. **Play Console:** store listing/localization, 512×512 icon, 1024×500 feature graphic, 2–8 real screenshots, content rating, target audience, app access, Data Safety and review।
9. **Release operations:** Play internal test, install/update on target phone, production review and Google approval।
10. **Final brand assets:** supplied original icon and banner processing/upload is paused under the owner’s instruction; keep under “बाकी” and do not substitute a drawn icon.

## अनुमानित प्रगति

| क्षेत्र | अनुमान |
|---|---:|
| Core app screens / service routes in code | 85% |
| Firebase/Auth/Firestore code and rules | 80% |
| Food order + payment code path | 75% |
| Admin/provider management code | 75% |
| Automated CI build checks | 90% |
| Real-device and real-account E2E | 25% |
| Play Store listing/content preparation | 75% |
| Play Console declarations and review | 10% |

**समग्र launch readiness estimate: 65%.** यह weighted engineering estimate है, feature count नहीं। सबसे बड़ा शेष जोखिम real-device/real-account E2E, final Data Safety verification और Play Console review है।

## Release रोकने की शर्तें
- कोई भी payment/UPI mismatch या duplicate order।
- GPS/permission flow से गलत delivery location।
- किसी service का customer-to-admin flow अधूरा।
- विवाह परिचय में consent/privacy failure।
- Firestore rules से unauthorized data access।
- Data Safety और Privacy Policy में mismatch।
- Play Console की unresolved blocking error।

## Scope protection
इस checklist में सदस्यता card, किसी service को हटाने, payment method बदलने या Firebase/Google Cloud billing चालू करने का कोई प्रस्ताव नहीं है।
