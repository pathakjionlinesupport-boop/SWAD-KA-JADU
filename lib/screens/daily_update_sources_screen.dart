import 'package:flutter/material.dart';

class DailyUpdateSourcesScreen extends StatelessWidget {
  const DailyUpdateSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('स्रोत और लाइसेंस')),
    body: ListView(padding: const EdgeInsets.all(16), children: const [
      Text('ऑफलाइन दैनिक सामग्री', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      Text('सुविचार, कहानी, पहेली, श्लोक, चौपाई, सरकारी दस्तावेज़ मार्गदर्शन, घरेलू सुरक्षा सुझाव और पर्व-स्मरण ऐप के साथ बंडल हैं। ये इंटरनेट के बिना चलते हैं और डिवाइस की स्थानीय तारीख के अनुसार सामग्री बदलते हैं। सरकारी जानकारी सामान्य मार्गदर्शन है; आवेदन से पहले संबंधित सरकारी पोर्टल पर मौजूदा नियम जाँचें।'),
      SizedBox(height: 16),
      Text('हिंदू पंचांग गणना', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      Text('तिथि/पक्ष और चंद्र-महीना औसत सिनोडिक चंद्र-चक्र से ऑफलाइन अनुमानित हैं। यह स्थान-विशिष्ट द्रिक पंचांग नहीं है; नक्षत्र, योग, करण, सूर्योदय-आधारित व्रत निर्णय और स्थानीय पर्व-मुहूर्त का प्रमाणित विकल्प नहीं है। महत्वपूर्ण धार्मिक निर्णय स्थानीय पंचांग से सत्यापित करें।'),
      SizedBox(height: 16),
      Text('मौसम स्रोत', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      Text('Open-Meteo Forecast API • https://open-meteo.com/ • मौसम डेटा लाइसेंस CC BY 4.0. Attribution: Weather data by Open-Meteo (open-meteo.com). मौसम कार्ड केवल सफल API उत्तर पर दिखता है; इंटरनेट न होने पर छिपा रहता है।'),
      SizedBox(height: 16),
      Text('डेटा ईमानदारी', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      Text('ऑफलाइन बंडल सामग्री और ऑनलाइन मौसम feed अलग हैं। मंडी भाव, सोना-चाँदी, ईंधन, नौकरी और नई सरकारी योजना के लाइव स्रोत इस बदलाव में कनेक्ट नहीं किए गए हैं; डेटा उपलब्ध न होने पर कार्ड नहीं दिखाया जाता। सरकारी आवेदन की वास्तविक in-app WebView सुविधा अभी लागू नहीं है।')
    ]),
  );
}
