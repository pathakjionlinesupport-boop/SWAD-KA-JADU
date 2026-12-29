import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
class AdminGeminiSettingsScreen extends StatelessWidget {
 AdminGeminiSettingsScreen({super.key});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Row(children:[BrandEmblem(size:30),SizedBox(width:9),Expanded(child:Text('GEMINI API SETTINGS'))])),body:const Padding(padding:EdgeInsets.all(20),child:Card(child:Padding(padding:EdgeInsets.all(18),child:Text('Gemini API Key अब मोबाइल ऐप में नहीं रखी जाती। सरकारी स्कीम worker इसे केवल GitHub Actions के GEMINI_API_KEY Repository Secret से पढ़ता है। इस स्क्रीन पर Key डालने या सेव करने की सुविधा बंद है.',style:TextStyle(fontSize:15,height:1.5))))));
}
