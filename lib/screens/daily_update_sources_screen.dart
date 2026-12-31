import 'package:flutter/material.dart';

class DailyUpdateSourcesScreen extends StatelessWidget {
  const DailyUpdateSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'स्रोत और लाइसेंस' : 'Sources & Licences')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(hi ? 'दैनिक सामग्री की वास्तविक उपलब्धता' : 'Actual daily-content availability', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? '500 कैटलॉग विषयों में से 483 स्थिर विषय अब दैनिक सामान्य मार्गदर्शन सहित खुलते हैं। 12 विषय लाइव स्रोत की जरूरत के कारण छिपे हैं: मंडी भाव, सोना भाव, चाँदी भाव, पेट्रोल भाव, डीजल भाव, नई सरकारी योजना, नई सरकारी नौकरी, निजी नौकरी अवसर, अप्रेंटिसशिप अवसर, रोजगार मेला सूचना, बस सेवा सूचना और रेल यात्रा सूचना। 5 अतिरिक्त विषय Open-Meteo और Frankfurter API के सफल उत्तर पर ही दिखते हैं: आज का मौसम, तापमान सूचना, हवा की स्थिति, आर्द्रता सूचना और दैनिक मुद्रा दर। स्थिर मार्गदर्शन को वर्तमान भाव, भर्ती, समय-सारणी या नई सरकारी घोषणा न समझें।'
          : 'Of the 500 catalogue topics, 483 static topics now open with general daily guidance. Twelve topics remain hidden until live sources are available: mandi, gold, silver, petrol, diesel, new government schemes, new government jobs, private job openings, apprenticeships, job fairs, live bus information and live rail information. Five additional topics depend on successful Open-Meteo and Frankfurter API responses: current weather, temperature, wind, humidity and daily currency rate. Static guidance is not a current price, vacancy, timetable or newly announced scheme.'),

        const SizedBox(height: 16),
        Text(hi ? 'सरकारी योजना और दस्तावेज़ स्रोत' : 'Government scheme and document sources', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'ई-श्रम: https://eshram.gov.in/ — असंगठित कामगार की पात्रता और निःशुल्क पंजीकरण।\nPM-KISAN: https://pmkisan.gov.in/ — किसान पात्रता, किस्त और पंजीकरण।\nउज्ज्वला: https://pmuy.gov.in/ — पात्रता, दस्तावेज़ और LPG वितरक के माध्यम से आवेदन।\nmyScheme: https://www.myscheme.gov.in/ — केंद्र/राज्य योजनाओं की पात्रता, लाभ और आवेदन प्रक्रिया।\nआयुष्मान भारत: https://beneficiary.nha.gov.in/ — लाभार्थी खोज और कार्ड प्रक्रिया।\nUIDAI: https://uidai.gov.in/ — आधार अपडेट और स्वीकार्य दस्तावेज़।\nमतदाता सेवा: https://voters.eci.gov.in/ — Form 6 और Form 8 आवेदन।\nGST: https://www.gst.gov.in/ — GST पंजीकरण और सेवाएँ।\nPassport Seva: https://www.passportindia.gov.in/ — पासपोर्ट आवेदन और दस्तावेज़। आवेदन से पहले संबंधित राज्य/योजना की नवीनतम शर्त और शुल्क देखें; किसी एजेंट को OTP/PIN न दें।'
          : 'e-Shram: https://eshram.gov.in/ — unorganised-worker eligibility and free registration.\nPM-KISAN: https://pmkisan.gov.in/ — farmer eligibility, instalments and registration.\nUjjwala: https://pmuy.gov.in/ — eligibility, documents and application through an LPG distributor.\nmyScheme: https://www.myscheme.gov.in/ — eligibility, benefits and application steps for central/state schemes.\nAyushman Bharat: https://beneficiary.nha.gov.in/ — beneficiary search and card process.\nUIDAI: https://uidai.gov.in/ — Aadhaar updates and accepted documents.\nVoter services: https://voters.eci.gov.in/ — Form 6 and Form 8.\nGST: https://www.gst.gov.in/ — GST registration and services.\nPassport Seva: https://www.passportindia.gov.in/ — passport applications and documents. Check the latest state/scheme conditions and fees before applying; never share OTPs or PINs with agents.'),

        const SizedBox(height: 16),
        Text(hi ? 'हिंदू पंचांग गणना' : 'Hindu calendar calculation', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'तिथि सूर्य और चंद्रमा के भू-केंद्रीय क्रांतिवृत्तीय देशांतर के अंतर से निकाली जाती है: प्रत्येक 12° का अंतर एक तिथि है। गणना Meeus के सूर्य-चंद्र भू-केंद्रीय खगोलीय स्थान मॉडल से होती है। चंद्र-महीने का नाम अमांत और पूर्णिमांत दोनों पद्धतियों में दिखता है। यह कार्ड वर्तमान तिथि बताता है; नक्षत्र, योग, करण, सूर्योदय-आधारित व्रत निर्णय और स्थानीय मुहूर्त इसमें शामिल नहीं हैं।'
          : 'Tithi is calculated from the difference between the geocentric ecliptic longitudes of the Moon and Sun; each 12° interval is one tithi. Positions use the Meeus geocentric Sun/Moon model. Both Amanta and Purnimanta lunar month names are shown. Nakshatra, yoga, karana, sunrise-based observances and local muhurta are not included.'),

        Text(hi
          ? 'आगामी पर्व तिथियाँ: Haridwar के स्थानीय पंचांग संदर्भ से जनवरी 2027 की तारीखें जोड़ी गई हैं। एकादशी/व्रत की तिथि परंपरा के अनुसार एक दिन बदल सकती है; ऐप में केवल अगला सूचीबद्ध पर्व दिखता है। संदर्भ: https://www.drikpanchang.com/ और https://www.astrolal.com/panchang/india/haridwar/month/2027-01'
          : 'Upcoming festival dates: January 2027 dates are drawn from Haridwar city Panchang references. Ekadashi/vrat observance may vary by tradition; the app shows only the next listed observance. References: https://www.drikpanchang.com/ and https://www.astrolal.com/panchang/india/haridwar/month/2027-01'),
        
        const SizedBox(height: 16),
        Text(hi ? 'मुद्रा दर स्रोत' : 'Exchange-rate source', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'Frankfurter API • https://frankfurter.dev/ • मुफ्त सार्वजनिक reference-rate API, API key की जरूरत नहीं। USD/INR की नवीनतम उपलब्ध संदर्भ दर और प्रकाशन तारीख दिखती है; यह बैंक/मनी-चेंजर का खरीद-बिक्री भाव नहीं है। सफल उत्तर न मिलने पर विषय छिपता है।'
          : 'Frankfurter API • https://frankfurter.dev/ • Free public reference-rate API; no API key required. It shows the latest available USD/INR reference rate and publication date, not a bank or money-changer buy/sell quote. The topic is hidden when no valid response is returned.'),

        const SizedBox(height: 16),
        Text(hi ? 'मौसम स्रोत' : 'Weather source', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? 'Open-Meteo Forecast API • https://open-meteo.com/ • मौसम डेटा लाइसेंस CC BY 4.0। श्रेय: Weather data by Open-Meteo (open-meteo.com)। हरिद्वार का तापमान, हवा और आर्द्रता सफल API उत्तर पर ही दिखते हैं। वर्षा संभावना का फीड नहीं है, इसलिए वह विषय छिपा रहता है।'
          : 'Open-Meteo Forecast API • https://open-meteo.com/ • Weather data is licensed under CC BY 4.0. Attribution: Weather data by Open-Meteo (open-meteo.com). Haridwar temperature, wind and humidity appear only after a valid API response. There is no precipitation-probability feed, so that topic stays hidden.'),

        const SizedBox(height: 16),
        Text(hi ? 'डेटा ईमानदारी' : 'Data transparency', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(hi
          ? '500 में से 483 स्थिर विषय उपलब्ध हैं, 12 लाइव-स्रोत वाले विषय अभी छिपे हैं और 5 API विषय सफल नेटवर्क उत्तर पर दिखते हैं। 483 स्थिर विषयों की पूरी नामवार सूची docs/TOPIC_VISIBILITY_AUDIT.md में है। स्थिर सामग्री वर्तमान भाव या भर्ती का दावा नहीं करती। सरकारी आवेदन अपने-आप submit नहीं होता। स्वास्थ्य सामग्री सामान्य जानकारी है, चिकित्सा सलाह नहीं।'
          : '500 catalogue names do not mean 500 live topics. On 31 December 2026, 203 topics have matching bundled content; 5 additional API topics depend on network access and valid responses. If all five API topics are available, 208 topics appear and the remaining 292 are hidden; each failed API reduces the visible count and increases the hidden count by one. Offline content is not external live news, government announcements, vacancies or market prices. Automatic submission or an in-app government-application WebView is not implemented in this module. Health content is general information, not medical advice.'),
      ]),
    );
  }
}
