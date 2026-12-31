import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
 Widget _detailLine(String label, Object? value) => Padding(
  padding: const EdgeInsets.only(top: 14),
  child: Text.rich(TextSpan(children:[
   TextSpan(text:'$label: ',style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800,height:1.45)),
   TextSpan(text:(value??'उपलब्ध नहीं').toString(),style:const TextStyle(fontSize:19,height:1.5)),
  ])),
 );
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
  _bannerCarousel(Localizations.localeOf(context).languageCode == 'en'),
  Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[Expanded(child:DropdownButton<String>(isExpanded:true,value:region,items:[DropdownMenuItem(value:'central',child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Central Government' : 'केंद्र सरकार')),DropdownMenuItem(value:'punjab',child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Punjab' : 'पंजाब'))],onChanged:(v)=>setState(()=>region=v!))),const SizedBox(width:8),Expanded(child:DropdownButton<String>(isExpanded:true,value:category,items:categories.map((v)=>DropdownMenuItem(value:v.id,child:Text(Localizations.localeOf(context).languageCode == 'en' ? v.en : v.hi))).toList(),onChanged:(v)=>setState(()=>category=v!)))])),
  Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:TextField(decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:Localizations.localeOf(context).languageCode == 'en' ? 'Search schemes or departments' : 'योजना या विभाग खोजें'),onChanged:(v)=>setState(()=>search=v.trim().toLowerCase()))),
  Expanded(child:StreamBuilder(stream:FirebaseFirestore.instance.collection('governmentSchemes').where('status',isEqualTo:'approved').where('region',isEqualTo:region).snapshots(),builder:(c,s){
   if(s.hasError)return Center(child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Government information is currently unavailable.' : 'सरकारी जानकारी अभी उपलब्ध नहीं है।'));if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final now=DateTime.now();final rows=s.data!.docs.where((d){final x=d.data();final rawDeadline=x['deadline']; final deadline=rawDeadline is Timestamp?rawDeadline.toDate():(rawDeadline is String?DateTime.tryParse(rawDeadline):null);return (deadline==null||deadline.isAfter(now))&&_matchesCategory(x, category)&&('${x['name']} ${x['department']}').toLowerCase().contains(search);}).toList();
   rows.sort((a,b)=>((a.data()['priority']??99) as num).compareTo((b.data()['priority']??99) as num));
   if(rows.isEmpty)return Center(child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'No approved information is available yet.' : 'अभी कोई मंज़ूर जानकारी उपलब्ध नहीं है।'));
   return ListView(padding:const EdgeInsets.only(bottom:150),children:rows.map((d){
    final x=d.data();final english=Localizations.localeOf(context).languageCode=='en';
    final isJob=x['type']=='job';
    final source=(x['sourceUrl']??'').toString().trim();
    final apply=(x['applyUrl']??'').toString().trim();
    final title=(x['nameHindi']??x['name']??'').toString();
    final department=(x['department']??'').toString().trim();
    return Card(margin:const EdgeInsets.fromLTRB(12,8,12,12),child:ExpansionTile(
     tilePadding:const EdgeInsets.symmetric(horizontal:18,vertical:12),
     childrenPadding:const EdgeInsets.fromLTRB(18,4,18,22),
     title:Text(title,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w900,height:1.25)),
     subtitle:Padding(padding:const EdgeInsets.only(top:8),child:Text(english ? [if(department.isNotEmpty)department,if(isJob)'Government job' else 'Government scheme'].join(' • ') : [if(department.isNotEmpty)department,if(isJob)'सरकारी नौकरी' else 'सरकारी योजना'].join(' • '),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w600,height:1.4))),
     children:[
      if(isJob)...[
       _detailLine(english?'Posts':'पद',x['posts']),
       _detailLine(english?'Education':'पढ़ाई',x['education']),
       _detailLine(english?'Age':'उम्र',x['age']),
       _detailLine(english?'Fee':'फीस',x['fee']),
       _detailLine(english?'Application starts':'आवेदन शुरू',x['formStart']),
       _detailLine(english?'Last date':'अंतिम तारीख','${x['deadline']??'उपलब्ध नहीं'} ${x['deadlineTime']??''}'.trim()),
       _detailLine(english?'Exam date':'परीक्षा तारीख',x['examDate']??'घोषित नहीं'),
      ]else...[
       _detailLine(english?'Benefit':'लाभ',x['benefit']),
       _detailLine(english?'Who can apply':'कौन ले सकता है',x['eligibility']),
       _detailLine(english?'Where and how to apply':'कहाँ और कैसे आवेदन करें',x['howToApply']),
       _detailLine(english?'Last date':'अंतिम तारीख',x['deadline']??'घोषित नहीं'),
      ],
      _detailLine(english?'Required documents':'जरूरी कागज़',x['documents']),
      const SizedBox(height:18),
      Wrap(spacing:10,runSpacing:8,children:[
       if(source.startsWith('https://'))OutlinedButton.icon(onPressed:() async {
         await Clipboard.setData(ClipboardData(text: source));
         if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Official source link copied':'सरकारी स्रोत का लिंक कॉपी हुआ')));
       },icon:const Icon(Icons.copy_rounded),label:Text(english?'Copy official source link':'सरकारी स्रोत लिंक कॉपी करें',style:const TextStyle(fontSize:16))),
       if(apply.startsWith('https://')&&apply!=source)FilledButton.tonalIcon(onPressed:() async {
         await Clipboard.setData(ClipboardData(text: apply));
         if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Apply link copied':'आवेदन लिंक कॉपी हुआ')));
       },icon:const Icon(Icons.copy_rounded),label:Text(english?'Copy Apply link':'आवेदन लिंक कॉपी करें',style:const TextStyle(fontSize:16))),
      ]),
     ],
    ));
   }).toList());  })),
  Padding(padding:const EdgeInsets.all(10),child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'This is not a government app. Information is sourced from government websites.' : 'यह सरकारी ऐप नहीं है। जानकारी सरकारी वेबसाइट से ली गई है।',textAlign:TextAlign.center))
 ]));
}
