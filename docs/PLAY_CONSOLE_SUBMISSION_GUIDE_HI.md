# Google Play Console Submission Guide — SWAD KA JADU (हिंदी)

यह guide app-build-1456 के पूर्व release record और repository के वर्तमान दस्तावेज़ों पर आधारित है। Play Console के menu labels बदल सकते हैं।

## Store listing सामग्री
- App name, Hindi/English short description और full description: docs/PLAY_STORE_LISTING.md
- Data Safety verification worksheet: docs/PLAY_STORE_DATA_SAFETY_HI.md
- 8 phone screenshot plan: docs/PLAY_STORE_SCREENSHOTS_HI.md
- Launch readiness / remaining tests: docs/LAUNCH_READINESS_HI.md

## Graphics और screenshots
- App icon: 512×512 PNG, max 1 MB. Owner-supplied icon processing/upload फिलहाल बाकी है।
- Feature graphic: 1024×500 PNG/JPEG. Owner-supplied banner processing/upload फिलहाल बाकी है।
- Phone screenshots: 2–8 genuine screenshots, PNG/JPEG, max 8 MB each; dimensions 320–3840 px. Real-device capture बाकी है।

## Play Console में क्रम
1. Chrome में https://play.google.com/console खोलें और Developer account से login करें।
2. App चुनें। नया app हो तो Create app में app name, language, App/Game, Free/Paid और contact email सही भरें।
3. Grow users → Store presence → Main store listing खोलें।
4. Listing doc से Hindi और English localization का app name, short और full description भरें।
5. Graphics में 512×512 app icon और 1024×500 feature graphic upload करें जब final files उपलब्ध हों।
6. 8 screenshots doc के क्रम में वास्तविक phone screenshots लेकर upload करें।
7. Policy and programs → App content → Privacy policy में https://swad-ka-jadu.web.app/privacy-policy.html डालें।
8. Data Safety form को checklist के हर प्रश्न के लिए final AAB manifest, SDKs और live data flows से मिलाकर भरें। किसी unknown उत्तर पर अनुमान न लगाएँ।
9. Test and release → Internal testing में verified signed AAB upload करें। पहले internal test करें।
10. Fresh account से login, GPS, food order, existing UPI/UTR flow, seven services, deletion request और app update जाँचें।
11. सभी blocking issues दूर होने पर ही Production release और review भेजें। Google approval से पहले app को published न मानें।

## सुरक्षा सीमाएँ
- Membership card, services, payment method और Firebase billing में बदलाव इस प्रक्रिया का हिस्सा नहीं।
- Firebase/Google Cloud billing enable न करें।
- Real-device screenshots या Data Safety confirmation के बिना Play Console listing को पूरी तरह ready न बताएं।
