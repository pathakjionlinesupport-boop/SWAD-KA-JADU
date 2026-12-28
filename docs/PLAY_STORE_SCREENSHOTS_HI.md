# Google Play Store Screenshots — हिंदी सूची

अंतिम signed release build से वास्तविक screenshots लें। किसी test account का नाम, फोन, ईमेल, ग्राहक ID, GPS pin, UTR, QR, बैंक विवरण या निजी विवाह/सेवा प्रोफाइल सार्वजनिक screenshot में न दिखाएँ। Demo account और साफ़ sample data इस्तेमाल करें।

## प्राथमिक 8 screenshots (फोन)

1. **मुख्य स्क्रीन / सेवा चयन** — SWAD KA JADU ब्रांड, हरिद्वार में उपलब्धता और सभी सात सेवाओं के साफ़ cards।
2. **भोजन मेन्यू** — शुद्ध शाकाहारी categories और असली dish photos; पहला स्क्रीन food identity दिखाए।
3. **Dish विवरण और Cart** — dish, quantity, price/discount और cart total स्पष्ट।
4. **Delivery Location और Checkout** — GPS pin/डिलीवरी area और मौजूदा payment विकल्प; वास्तविक QR/UPI ID या ग्राहक location को blur/छिपाएँ।
5. **My Orders / Status** — sample order की स्थिति; UTR और निजी ग्राहक विवरण न दिखें।
6. **Ghar Seva + Sanskar Seva** — सेवा category, request विवरण और तारीख/स्थान चुनने का customer flow।
7. **Daawat + Haridwar Yatra** — catering event/menu/guest count और travel vehicle/room request flow।
8. **Vivah Sangam + Rozgar Sangam** — विवाह परिचय की privacy/consent जानकारी और worker skill registration; वास्तविक profiles/contacts न दिखाएँ।

## वैकल्पिक screenshots (यदि Play listing gallery में जगह हो)

9. **Booking details/status** — customer को request review और status कैसे दिखता है।
10. **Account / Help / Privacy** — support contact और privacy policy link।

## Capture और quality checklist

- Final release APK/AAB से capture करें, debug build या Figma/mockup से नहीं।
- एक ही भाषा/brand style रखें; Hindi और English listing के लिए अलग localized screenshots बनाएं।
- UI text पढ़ने योग्य हो; status bar notifications, personal details और debug banners हटाएँ।
- Admin-only screens, Admin controls, internal AI Drafts, payment verification console या Firebase console को customer-facing store screenshots में न दिखाएँ।
- Screenshots में ऐसा feature न दिखाएँ जो live build में उपलब्ध/सक्रिय न हो।
- हर screenshot को उसी customer flow से जोड़ें जिसका Play description में दावा है।
