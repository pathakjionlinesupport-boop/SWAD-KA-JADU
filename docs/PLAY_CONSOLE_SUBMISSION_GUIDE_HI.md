# Google Play Console Submission Guide — SWAD KA JADU (हिंदी)

यह गाइड Release `app-build-1456` और मौजूदा ऐप की जानकारी पर आधारित है। Play Console के बटन/मेन्यू नाम समय के साथ बदल सकते हैं।

## पहले तैयार फाइलें

1. **App icon:** 512 × 512 px PNG, अधिकतम 1 MB। Play Store listing icon, Android launcher icon से अलग upload होता है।
2. **Feature graphic:** 1024 × 500 px, JPEG या 24-bit PNG (alpha/transparency नहीं)।
3. **Phone screenshots:** कम-से-कम 2 और अधिकतम 8। PNG/JPEG, प्रत्येक 8 MB तक; दोनों dimensions 320–3840 px। असली release app से लिए गए screenshots ही इस्तेमाल करें।
4. **App name:** English `SWAD KA JADU`; Hindi `स्वाद का जादू`।
5. **Short description:** Hindi `हरिद्वार में शुद्ध शाकाहारी खाना और स्थानीय सेवाएँ।`; English `Pure vegetarian food in Haridwar, plus local services.`
6. **Full descriptions:** `docs/PLAY_STORE_LISTING.md` में Hindi और English दोनों।
7. **Privacy Policy:** `https://swad-ka-jadu.web.app/privacy-policy.html`
8. **Account deletion:** `https://swad-ka-jadu.web.app/delete-account.html`
9. **Google Play AAB:** Release `app-build-1456` का `app-release.aab`।

## मोबाइल पर Play Console में क्रम

1. Chrome में `https://play.google.com/console` खोलें और उसी Developer account से login करें।
2. App सूची में SWAD KA JADU चुनें। अगर app अभी बनाया नहीं है, तो **Create app** दबाएँ; नाम, default language, App (Game नहीं), Free/Paid और contact email भरें। Free/Paid वही चुनें जो आपके वास्तविक business model के अनुसार है—यह गाइड कोई billing setup नहीं करती।
3. Dashboard में **Set up your app** के सभी आवश्यक tasks खोलें। पहले App access, Ads, Content rating और Target audience के प्रश्न ईमानदारी से भरें।
4. **Grow users → Store presence → Main store listing** (या Store listings) खोलें।
5. App name, Short description और Full description के Hindi/English text `docs/PLAY_STORE_LISTING.md` से भरें। Character limits: App name 30, Short description 80, Full description 4,000।
6. Graphics में App icon पर 512×512 PNG upload करें; Feature graphic पर 1024×500 graphic upload करें।
7. Phone screenshots में final app के 2–8 वास्तविक screenshots upload करें। क्रम रखें: Home/services, Food menu, Dish/cart, Checkout (private details छिपाकर), My Orders, Ghar/Sanskar, Daawat/Travel, Vivah/Rozgar। Admin-only screens या fake/mock screens न डालें।
8. Store listing Save करें। Hindi और English localization उपलब्ध हो तो अलग-अलग भाषा चुनकर उसी भाषा का नाम, छोटा और बड़ा विवरण भरें।
9. **Policy and programs → App content → Privacy policy** खोलें, Start declaration/Manage दबाएँ और `https://swad-ka-jadu.web.app/privacy-policy.html` डालकर Save करें।
10. **Data safety** declaration खोलें। `docs/PLAY_STORE_DATA_SAFETY_HI.md` को guide मानें, लेकिन release SDK/actual flows जाँचकर ही data collected/shared, purposes, encryption और deletion के जवाब चुनें। अनुमान लगाकर जवाब न दें।
11. **Test and release → Internal testing** खोलें → Create new release → Android App Bundle में `app-release.aab` upload करें। Release notes भरें और Save करें। पहले internal test करें।
12. Internal test में install करके login, GPS, food order, payment/UTR, सातों service routes और privacy/deletion links जाँचें।
13. Test ठीक हो और Play Console की सभी red errors खत्म हों, तभी **Production → Create new release** में वही verified AAB चुनें। Release notes लिखें, Review release दबाएँ, फिर Publish/Start rollout to production करें।
14. **Publishing overview** में pending changes review/Send for review दबाएँ। Google की review मंजूरी आने तक app को published न मानें।

## अभी भी असली डिवाइस पर जरूरी

- Store listing screenshots को developer के वास्तविक app/device से capture करना होगा। इस repository/CI से वास्तविक Android phone screenshots नहीं लिए जा सकते।
- Data Safety के अंतिम उत्तर Play Console में release के SDK और सभी data flows देखकर developer को confirm करने हैं।
- Play Console review, developer identity checks, app access instructions और Google approval बाहरी प्रक्रिया हैं।

## सुरक्षा/सीमा

इस प्रक्रिया में सदस्यता कार्ड, Firestore rules, services, payment method या Firebase billing plan बदलने की जरूरत नहीं है। Firebase/Google Cloud billing enable न करें।
