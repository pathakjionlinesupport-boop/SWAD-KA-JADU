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
          ? 'सुविचार, कहानी, पहेली, श्लोक, चौपाई, सरकारी दस्तावेज़ मार्गदर्शन, घरेलू सुरक्षा सुझाव और पर्व-स्मरण ऐप के साथ बंडल हैं। ये इंटरनेट के बिना चलते हैं और डिवाइस की स्थानीय तारीख के अनुसार सामग्री बदलते हैं। सरकारी जानकारी सामान्य मार्गदर्शन है; आवेदन से पहले संबंधित सरकारी पोर्टल पर मौजूदा नियम जाँचें।'
          : 'Thoughts, stories, riddles, shlokas, chaupais, government-document guidance, home-safety tips and festival reminders are bundled with the app. They work offline and rotate using the device date. Government guidance is general information; check the relevant official portal for current rules before applying.'),
        const SizedBox(height: 16),
        Text(hi ? 'हिंदू पंचांग गणना' : 'Hindu calendar calculation', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'तिथि सूर्य और चंद्रमा के भू-केंद्रीय क्रांतिवृत्तीय देशांतर के अंतर से निकाली जाती है: प्रत्येक 12° का अंतर एक तिथि है। गणना Meeus के सूर्य-चंद्र भू-केंद्रीय खगोलीय स्थान मॉडल से होती है। चंद्र-महीने का नाम अमांत और पूर्णिमांत दोनों पद्धतियों में दिखता है। Meeus मॉडल में चंद्र देशांतर की प्रकाशित त्रुटि लगभग 0.3° और सूर्य की 0.01° से कम है; तिथि वास्तविक सूर्य-चंद्र देशांतर-अंतर के प्रत्येक 12° से निकाली जाती है। यह कार्ड वर्तमान समय की तिथि बताता है; नक्षत्र, योग, करण, सूर्योदय-आधारित व्रत निर्णय और स्थानीय मुहूर्त इसमें शामिल नहीं हैं।'
          : 'Tithi is calculated from the difference between the geocentric ecliptic longitudes of the Moon and Sun: each 12° interval is one tithi. Positions are calculated with Meeus geocentric Sun/Moon position model. Both Amanta and Purnimanta lunar month names are shown. The Moon longitude model has a published accuracy of about 0.3° and the Sun model is under 0.01°. The 12° tithi divisions are computed from their actual geocentric ecliptic longitudes. This card reports the current tithi; nakshatra, yoga, karana, sunrise-based observances and local muhurta are not included.'),
        const SizedBox(height: 12),
        Text(hi ? 'खगोलीय कोड का लाइसेंस' : 'Astronomical code licence', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(hi
          ? 'Meeus सूर्य-चंद्र स्थिति श्रृंखला MIT लाइसेंस वाले moon_sighting प्रोजेक्ट से अनुकूलित है। पूरा लाइसेंस नोटिस ऐप रिपॉजिटरी में third_party/licenses/moon_sighting_LICENSE.txt में है।'
          : 'The Meeus Sun/Moon position series is adapted from the MIT-licensed moon_sighting project by Aric Camarata. The full licence notice is in third_party/licenses/moon_sighting_LICENSE.txt in the app repository.'),
        const SizedBox(height: 16),
        Text(hi ? 'मौसम स्रोत' : 'Weather source', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'Open-Meteo Forecast API • https://open-meteo.com/ • मौसम डेटा लाइसेंस CC BY 4.0। श्रेय: Weather data by Open-Meteo (open-meteo.com)। मौसम कार्ड केवल सफल API उत्तर पर दिखता है; इंटरनेट न होने पर छिपा रहता है।'
          : 'Open-Meteo Forecast API • https://open-meteo.com/ • Weather data is licensed under CC BY 4.0. Attribution: Weather data by Open-Meteo (open-meteo.com). The weather card appears only after a successful API response and stays hidden offline.'),
        const SizedBox(height: 16),
        Text(hi ? 'डेटा ईमानदारी' : 'Data transparency', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'ऑफलाइन बंडल सामग्री और ऑनलाइन मौसम feed अलग हैं। मंडी भाव, सोना-चाँदी, ईंधन, नौकरी और नई सरकारी योजना के लाइव स्रोत इस बदलाव में कनेक्ट नहीं किए गए हैं; डेटा उपलब्ध न होने पर कार्ड नहीं दिखाया जाता। सरकारी आवेदन की वास्तविक in-app WebView सुविधा अभी लागू नहीं है।'
          : 'Bundled offline content is separate from the online weather feed. Live sources for mandi prices, gold/silver, fuel, jobs and new government schemes are not connected in this release; cards stay hidden when data is unavailable. The in-app WebView flow for government applications is not implemented yet.'),
      ]),
    );
  }
}
