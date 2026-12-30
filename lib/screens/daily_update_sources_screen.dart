import 'package:flutter/material.dart';
class DailyUpdateSourcesScreen extends StatelessWidget {
 const DailyUpdateSourcesScreen({super.key});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('स्रोत और लाइसेंस')),body:ListView(padding:const EdgeInsets.all(16),children:const [
 Text('Open-Meteo',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
 Text('मौसम डेटा: Open-Meteo Forecast API • https://open-meteo.com/ • डेटा लाइसेंस CC BY 4.0. Attribution: Weather data by Open-Meteo (open-meteo.com).'),
 SizedBox(height:16),
 Text('डेटा ईमानदारी',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
 Text('केवल सफलतापूर्वक प्राप्त और जाँचा गया डेटा ग्राहक कार्ड में दिखेगा। अन्य स्रोत उपलब्ध न होने पर संबंधित कार्ड छिपा रहेगा। ऐप किसी बाहरी वेबसाइट पर ग्राहक को नहीं भेजता। सरकारी आवेदन की वास्तविक in-app WebView सुविधा अभी इस मॉड्यूल में लागू नहीं है।'),
 SizedBox(height:16),
 Text('पंचांग सीमा',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
 Text('वर्तमान हिंदी महीना केवल अनुमानित स्थानीय लेबल है। प्रमाणित ऑफलाइन तिथि, नक्षत्र, योग, करण और त्योहार पंचांग dataset अभी शामिल नहीं है।')
 ]) );
}
