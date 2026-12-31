import 'package:flutter/material.dart';

class DailyUpdateSourcesScreen extends StatelessWidget {
  const DailyUpdateSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'स्रोत और लाइसेंस' : 'Sources & Licences')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(hi ? 'ऑफलाइन दैनिक सामग्री' : 'Offline daily content', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? '500 के सभी विषय 20 सामग्री समूहों में जोड़े गए हैं। हर समूह में 30 दिनों की तारीख-आधारित सामग्री है; विषय खोलते ही आज की सामग्री दिखती है और 30 दिन बाद चक्र दोहरता है। इसलिए ऐप के भीतर आज की सामग्री दिखाने की परिभाषा से 500/500 विषय लाइव हैं। इनमें से 5 विषयों पर अतिरिक्त बाहरी लाइव डेटा भी आता है; बाकी विषयों की दैनिक सामग्री ऐप में पहले से उपलब्ध ऑफलाइन सामग्री है, बाहरी लाइव समाचार/सरकारी अपडेट नहीं। व्रत की वास्तविक तिथि स्थानीय सूर्योदय पंचांग से और योजना की पात्रता/अंतिम तिथि संबंधित आधिकारिक सरकारी पोर्टल से जाँचें। स्वास्थ्य सुझाव सामान्य जानकारी हैं, चिकित्सा सलाह नहीं।'
          : 'All 500 topics are mapped to 20 content groups. Each group has 30 date-indexed daily entries; opening a topic displays that day\'s content and the cycle repeats after 30 days. By the in-app daily-content definition, all 500 of 500 topics are live. Five topics additionally receive external live data; the remaining topics show bundled offline daily content, not external live news or official government updates. Verify actual vrat dates with a local sunrise-based Panchang and scheme eligibility/deadlines on the relevant official portal. Health tips are general information, not medical advice.'),
        const SizedBox(height: 16),
        Text(hi ? 'हिंदू पंचांग गणना' : 'Hindu calendar calculation', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'तिथि सूर्य और चंद्रमा के भू-केंद्रीय क्रांतिवृत्तीय देशांतर के अंतर से निकाली जाती है: प्रत्येक 12° का अंतर एक तिथि है। गणना Meeus के सूर्य-चंद्र भू-केंद्रीय खगोलीय स्थान मॉडल से होती है। चंद्र-महीने का नाम अमांत और पूर्णिमांत दोनों पद्धतियों में दिखता है। Meeus मॉडल में चंद्र देशांतर की प्रकाशित त्रुटि लगभग 0.3° और सूर्य की 0.01° से कम है; तिथि वास्तविक सूर्य-चंद्र देशांतर-अंतर के प्रत्येक 12° से निकाली जाती है। यह कार्ड वर्तमान समय की तिथि बताता है; नक्षत्र, योग, करण, सूर्योदय-आधारित व्रत निर्णय और स्थानीय मुहूर्त इसमें शामिल नहीं हैं।'
          : 'Tithi is calculated from the difference between the geocentric ecliptic longitudes of the Moon and Sun: each 12° interval is one tithi. Positions are calculated with Meeus geocentric Sun/Moon position model. Both Amanta and Purnimanta lunar month names are shown. The Moon longitude model has a published accuracy of about 0.3° and the Sun model is under 0.01°. The 12° tithi divisions are computed from their actual geocentric ecliptic longitudes. This card reports the current tithi; nakshatra, yoga, karana, sunrise-based observances and local muhurta are not included.'),
        const SizedBox(height: 12),
        Text(hi ? 'स्थान के अनुसार सूर्योदय-सूर्यास्त' : 'Location-based sunrise and sunset', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'सूर्योदय और सूर्यास्त का समय ऐप के अंदर खगोलीय गणना से निकाला जाता है। इसके लिए फोन की स्थान अनुमति और GPS आवश्यक है। निर्देशांक केवल गणना के लिए उपयोग होते हैं; यह समय किसी बाहरी लाइव feed से नहीं आता।'
          : 'Sunrise and sunset are calculated on-device using the phone location and an astronomical solar-time formula. Location permission and GPS are required. Coordinates are used for the calculation and are not fetched from an external live feed.'),
        const SizedBox(height: 16),
        Text(hi ? 'खगोलीय कोड का लाइसेंस' : 'Astronomical code licence', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(hi
          ? 'Meeus सूर्य-चंद्र स्थिति श्रृंखला MIT लाइसेंस वाले moon_sighting प्रोजेक्ट से अनुकूलित है। पूरा लाइसेंस नोटिस ऐप रिपॉजिटरी में third_party/licenses/moon_sighting_LICENSE.txt में है।'
          : 'The Meeus Sun/Moon position series is adapted from the MIT-licensed moon_sighting project by Aric Camarata. The full licence notice is in third_party/licenses/moon_sighting_LICENSE.txt in the app repository.'),
        const SizedBox(height: 16),
        Text(hi ? 'मुद्रा दर स्रोत' : 'Exchange-rate source', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'Frankfurter API • https://frankfurter.dev/ • मुफ्त सार्वजनिक reference-rate API, API key की जरूरत नहीं। ऐप USD/INR की नवीनतम उपलब्ध संदर्भ दर और उसकी प्रकाशन तारीख दिखाता है; यह बैंक/मनी-चेंजर का वास्तविक खरीद-बिक्री भाव या ट्रेडिंग रेट नहीं है। सफल उत्तर न मिलने पर कार्ड छिपा रहता है।'
          : 'Frankfurter API • https://frankfurter.dev/ • Free public reference-rate API; no API key required. The app shows the latest available USD/INR reference rate and its publication date; it is not a bank/money-changer cash buy/sell quote or a trading rate. The card stays hidden when no valid response is available.'),
        const SizedBox(height: 16),
        Text(hi ? 'मौसम स्रोत' : 'Weather source', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'Open-Meteo Forecast API • https://open-meteo.com/ • मौसम डेटा लाइसेंस CC BY 4.0। श्रेय: Weather data by Open-Meteo (open-meteo.com)। मौसम कार्ड केवल सफल API उत्तर पर दिखता है; इंटरनेट न होने पर छिपा रहता है।'
          : 'Open-Meteo Forecast API • https://open-meteo.com/ • Weather data is licensed under CC BY 4.0. Attribution: Weather data by Open-Meteo (open-meteo.com). The weather card appears only after a successful API response and stays hidden offline.'),
        const SizedBox(height: 16),
        Text(hi ? 'डेटा ईमानदारी' : 'Data transparency', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'इस संस्करण में ऐप की परिभाषा के अनुसार 500/500 विषय लाइव हैं, क्योंकि हर विषय खोलने पर आज की तारीख-आधारित सामग्री मिलती है। इनमें 20 सामग्री समूह हैं और प्रत्येक में 30 दिनों की सामग्री है। अलग से 2 बाहरी ऑनलाइन स्रोत—Open-Meteo मौसम और Frankfurter USD/INR reference rate—5 विषयों को वास्तविक API डेटा देते हैं। व्रत-त्योहार स्मरण, सरकारी योजना मार्गदर्शन, नौकरी तैयारी सवाल, अंग्रेजी शब्द, गणित पहेली और सामान्य स्वास्थ्य सुझाव bundled offline सामग्री हैं; इन्हें सरकारी/समाचार/रोजगार के बाहरी live feeds न समझें। मंडी भाव, सोना-चाँदी, ईंधन और वास्तविक नई नौकरी/योजना सूचनाओं के live feeds अभी जुड़े नहीं हैं। डेटा उपलब्ध न होने पर ऑनलाइन कार्ड छिपता है। सरकारी आवेदन की वास्तविक in-app WebView सुविधा अभी लागू नहीं है।'
          : 'By the app\'s daily-content definition, all 500 of 500 topics are live because opening each topic shows today\'s date-indexed content. There are 20 content groups with 30 days of entries each. Separately, 2 external online sources—Open-Meteo weather and Frankfurter USD/INR reference rates—provide actual API-backed data to 5 topics. Vrat/festival reminders, government-scheme guidance, job-practice questions, English words, math puzzles and general health tips are bundled offline content, not external live government/news/job feeds. Live feeds for mandi prices, gold/silver, fuel, actual new job vacancies and newly announced schemes are not connected yet. Online cards are hidden when data is unavailable. The in-app WebView flow for government applications is not implemented.'),
      ]),
    );
  }
}
