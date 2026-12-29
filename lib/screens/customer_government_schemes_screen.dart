import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomerGovernmentSchemesScreen extends StatefulWidget {
 const CustomerGovernmentSchemesScreen({super.key});
 @override State<CustomerGovernmentSchemesScreen> createState()=>_CustomerGovernmentSchemesScreenState();
}
class _CustomerGovernmentSchemesScreenState extends State<CustomerGovernmentSchemesScreen>{
 final PageController bannerController=PageController(); Timer? timer; int banner=0; String region='central',category='all',search='';
 static const categories = <({String id, String hi, String en, List<String> aliases})>[
  (id:'all', hi:'सभी', en:'All categories', aliases:[]),
  (id:'farmer', hi:'किसान', en:'Farmers', aliases:['किसान','farmer','farmers']),
  (id:'women', hi:'महिला', en:'Women', aliases:['महिला','women','women empowerment']),
  (id:'students', hi:'छात्र', en:'Students', aliases:['छात्र','student','students']),
  (id:'senior', hi:'बुजुर्ग', en:'Senior citizens', aliases:['बुजुर्ग','senior','senior citizens','elderly']),
  (id:'workers', hi:'मजदूर', en:'Workers', aliases:['मजदूर','worker','workers','labour','labor']),
  (id:'shops', hi:'दुकानदार', en:'Shopkeepers', aliases:['दुकानदार','shopkeeper','shopkeepers','small business']),
  (id:'health', hi:'सेहत', en:'Health', aliases:['सेहत','health','healthcare']),
  (id:'housing', hi:'घर', en:'Housing', aliases:['घर','housing','home']),
  (id:'agriculture', hi:'खेती', en:'Agriculture', aliases:['खेती','agriculture','farming']),
  (id:'postal', hi:'डाक विभाग', en:'Postal services', aliases:['डाक विभाग','postal','post office']),
  (id:'food', hi:'फूड विभाग', en:'Food department', aliases:['फूड विभाग','food department','food']),
  (id:'jobs', hi:'सरकारी नौकरी', en:'Government jobs', aliases:['सरकारी नौकरी','government job','government jobs','jobs']),
 ];
 bool _matchesCategory(Map<String,dynamic> data, String selected) {
  if (selected == 'all') return true;
  if (selected == 'jobs') return data['type'] == 'job';
  final option = categories.firstWhere((item) => item.id == selected);
  final raw = (data['category'] ?? '').toString().trim().toLowerCase();
  return option.aliases.any((alias) => alias.toLowerCase() == raw);
 }
 String _categoryLabel(String? raw, bool english) {
  final value = (raw ?? '').trim().toLowerCase();
  for (final option in categories) {
   if (option.id != 'all' && option.aliases.any((alias) => alias.toLowerCase() == value)) {
    return english ? option.en : option.hi;
   }
  }
  return raw ?? '';
 }
 @override void initState(){super.initState();_initBanner();}
 void _initBanner(){timer=Timer.periodic(const Duration(seconds:4),(_){if(!mounted||!bannerController.hasClients)return;final next=(banner+1)%5;bannerController.animateToPage(next,duration:const Duration(milliseconds:650),curve:Curves.easeInOut);});}
 @override void dispose(){timer?.cancel();bannerController.dispose();super.dispose();}
 Widget _bannerSlide({required IconData icon,required String title,required String subtitle,List<Color>? colors})=>Container(
  margin:const EdgeInsets.symmetric(horizontal:3,vertical:4),padding:const EdgeInsets.symmetric(horizontal:18,vertical:12),
  decoration:BoxDecoration(gradient:LinearGradient(colors:colors??[Colors.teal.shade900,Colors.green.shade600]),borderRadius:BorderRadius.circular(18),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.13),blurRadius:9,offset:const Offset(0,4))]),
  child:Row(children:[Container(width:58,height:58,decoration:BoxDecoration(color:Colors.white.withOpacity(.16),shape:BoxShape.circle),child:Icon(icon,color:Colors.white,size:32)),const SizedBox(width:14),Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w800),maxLines:1,overflow:TextOverflow.ellipsis),const SizedBox(height:5),Text(subtitle,style:TextStyle(color:Colors.white.withOpacity(.92),fontSize:12),maxLines:2,overflow:TextOverflow.ellipsis)]))]));
 Widget _bannerCarousel(bool english)=>Column(children:[
  SizedBox(height:126,child:PageView(controller:bannerController,onPageChanged:(v)=>setState(()=>banner=v),children:[
   _bannerSlide(icon:Icons.account_balance,title:english?'Government Schemes':'सरकारी योजनाएँ',subtitle:english?'Verified benefits and eligibility':'लाभ, पात्रता और आवेदन की जानकारी'),
   _bannerSlide(icon:Icons.school,title:english?'Education & Students':'शिक्षा और विद्यार्थी',subtitle:english?'Scholarships and student support':'छात्रवृत्ति और विद्यार्थी सहायता',colors:[Colors.indigo.shade800,Colors.blue.shade600]),
   _bannerSlide(icon:Icons.agriculture,title:english?'Farmers & Rural India':'किसान और ग्रामीण भारत',subtitle:english?'Agriculture and rural support':'खेती और ग्रामीण सहायता',colors:[Colors.brown.shade800,Colors.orange.shade700]),
   _bannerSlide(icon:Icons.work,title:english?'Government Jobs':'सरकारी नौकरियाँ',subtitle:english?'Read official notifications before applying':'Apply से पहले मूल अधिसूचना पढ़ें',colors:[Colors.blueGrey.shade900,Colors.teal.shade700]),
   _bannerSlide(icon:Icons.verified_user,title:english?'Official Information':'सही सरकारी जानकारी',subtitle:english?'Only verified source details are shown':'सिर्फ सत्यापित सरकारी जानकारी',colors:[Colors.deepPurple.shade800,Colors.purple.shade600]),
  ])),
  const SizedBox(height:4),Row(mainAxisAlignment:MainAxisAlignment.center,children:List.generate(5,(i)=>AnimatedContainer(duration:const Duration(milliseconds:250),margin:const EdgeInsets.symmetric(horizontal:3),width:banner==i?18:6,height:6,decoration:BoxDecoration(color:banner==i?Colors.teal.shade700:Colors.grey.shade400,borderRadius:BorderRadius.circular(9)))))
 ]); @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Government Schemes' : 'सरकारी स्कीम')),body:Column(children:[
  _bannerCarousel(Localizations.localeOf(context).languageCode == 'en')child:Center(child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Government Schemes • Update ${banner%5+1}' : 'सरकारी योजनाएँ • सूचना क्रम ${banner%5+1}',style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.bold)))),
  Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[Expanded(child:DropdownButton<String>(isExpanded:true,value:region,items:[DropdownMenuItem(value:'central',child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Central Government' : 'केंद्र सरकार')),DropdownMenuItem(value:'punjab',child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Punjab' : 'पंजाब'))],onChanged:(v)=>setState(()=>region=v!))),const SizedBox(width:8),Expanded(child:DropdownButton<String>(isExpanded:true,value:category,items:categories.map((v)=>DropdownMenuItem(value:v.id,child:Text(Localizations.localeOf(context).languageCode == 'en' ? v.en : v.hi))).toList(),onChanged:(v)=>setState(()=>category=v!)))])),
  Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:TextField(decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:Localizations.localeOf(context).languageCode == 'en' ? 'Search schemes or departments' : 'योजना या विभाग खोजें'),onChanged:(v)=>setState(()=>search=v.trim().toLowerCase()))),
  Expanded(child:StreamBuilder(stream:FirebaseFirestore.instance.collection('governmentSchemes').where('status',isEqualTo:'approved').where('region',isEqualTo:region).snapshots(),builder:(c,s){
   if(s.hasError)return Center(child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Government information is currently unavailable.' : 'सरकारी जानकारी अभी उपलब्ध नहीं है।'));if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final now=DateTime.now();final rows=s.data!.docs.where((d){final x=d.data();final rawDeadline=x['deadline']; final deadline=rawDeadline is Timestamp?rawDeadline.toDate():(rawDeadline is String?DateTime.tryParse(rawDeadline):null);return (deadline==null||deadline.isAfter(now))&&_matchesCategory(x, category)&&('${x['name']} ${x['department']}').toLowerCase().contains(search);}).toList();
   rows.sort((a,b)=>((a.data()['priority']??99) as num).compareTo((b.data()['priority']??99) as num));
   if(rows.isEmpty)return Center(child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'No approved information is available yet.' : 'अभी कोई मंज़ूर जानकारी उपलब्ध नहीं है।'));
   return ListView(children:rows.map((d){final x=d.data();return Card(margin:const EdgeInsets.symmetric(horizontal:12,vertical:5),child:ExpansionTile(title:Text('${x['nameHindi']??x['name']??''}'),subtitle:Text('${x['department']??''} • ${_categoryLabel(x['category']?.toString(), Localizations.localeOf(context).languageCode == 'en')}'),childrenPadding:const EdgeInsets.all(12),children:[
    Text((x['benefit']??x['eligibility']??'').toString()),
    if(x['type']=='job') Text(Localizations.localeOf(context).languageCode == 'en' ? 'Posts: ${x['posts']??'Not specified'}\nEducation: ${x['education']??'Not specified'}\nAge: ${x['age']??'Not specified'}\nFee: ${x['fee']??'Not specified'}\nForm: ${x['formStart']??'Not specified'} to ${x['deadline']??'Not specified'}\nExam: ${x['examDate']??'Not announced'}\nDocuments: ${x['documents']??'Not specified'}\n\nHow to apply:\n1. Prepare all required documents.\n2. Register on the official portal.\n3. Follow the specified photo and signature size.\n4. Pay fees only on the official portal.\n5. Keep a printed copy of the form.\n\nRequests for money in the name of a job are fraudulent. Never share your OTP.' : 'पद: ${x['posts']??'उल्लेख नहीं'}\nपढ़ाई: ${x['education']??'उल्लेख नहीं'}\nउम्र: ${x['age']??'उल्लेख नहीं'}\nफीस: ${x['fee']??'उल्लेख नहीं'}\nफॉर्म: ${x['formStart']??'उल्लेख नहीं'} से ${x['deadline']??'उल्लेख नहीं'}\nपरीक्षा: ${x['examDate']??'घोषित नहीं'}\nकागज़: ${x['documents']??'उल्लेख नहीं'}\n\nफॉर्म भरने का तरीका:\n1. सभी कागज़ तैयार करें।\n2. आधिकारिक पोर्टल पर पंजीकरण करें।\n3. निर्देशानुसार फोटो और हस्ताक्षर का आकार रखें।\n4. फीस केवल आधिकारिक पोर्टल पर भरें।\n5. फॉर्म का प्रिंट निकालकर रखें।\n\nनौकरी के नाम पर पैसे माँगने वाला फर्जी है। ओटीपी किसी को न दें.'),
    Text(Localizations.localeOf(context).languageCode == 'en' ? 'Benefits/eligibility: ${x['benefit']??''}\nDocuments: ${x['documents']??''}\nStarts: ${x['startDate']??'Not specified'}\nDeadline: ${x['deadline']??'Not announced'}' : 'लाभ/पात्रता: ${x['benefit']??''}\nदस्तावेज़: ${x['documents']??''}\nशुरू: ${x['startDate']??'उल्लेख नहीं'}\nआखिरी तारीख: ${x['deadline']??'घोषित नहीं'}'),
    TextButton(onPressed:()=>launchUrl(Uri.parse(x['sourceUrl']),mode:LaunchMode.externalApplication),child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Official source / Application link' : 'सरकारी स्रोत / आवेदन लिंक'))
   ]));}).toList());
  })),
  Padding(padding:const EdgeInsets.all(10),child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'This is not a government app. Information is sourced from government websites.' : 'यह सरकारी ऐप नहीं है। जानकारी सरकारी वेबसाइट से ली गई है।',textAlign:TextAlign.center))
 ]));
}
