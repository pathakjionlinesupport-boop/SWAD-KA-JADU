import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminGovernmentSchemesScreen extends StatefulWidget {
 const AdminGovernmentSchemesScreen({super.key});
 @override State<AdminGovernmentSchemesScreen> createState()=>_AdminGovernmentSchemesScreenState();
}
class _AdminGovernmentSchemesScreenState extends State<AdminGovernmentSchemesScreen>{
 final db=FirebaseFirestore.instance; bool busy=false; String status='';
 Future<void> request() async {
  if(busy)return; setState(()=>busy=true);
  try { final u=FirebaseAuth.instance.currentUser; if(u==null||!u.emailVerified) throw Exception('Admin सत्यापन उपलब्ध नहीं।');
   await db.collection('governmentSchemeRequests').add({'requestedBy':u.uid,'status':'queued','createdAt':FieldValue.serverTimestamp(),'scope':['central','punjab'],'domains':['myscheme.gov.in','pib.gov.in','punjab.gov.in','india.gov.in']});
   setState(()=>status='माँग Firestore में दर्ज है। GitHub Actions worker 15 मिनट तक ले सकता है।');
  } catch(e){setState(()=>status='माँग दर्ज नहीं हुई: $e');} finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> approve(QueryDocumentSnapshot<Map<String,dynamic>> d) async {
  final x=d.data(); final deadline=x['deadline'] is Timestamp ? (x['deadline'] as Timestamp).toDate() : null;
  await db.collection('governmentSchemes').doc(d.id).set({...x,'status':'approved','approvedAt':FieldValue.serverTimestamp(),'deleteAfter':deadline==null?null:Timestamp.fromDate(deadline.add(const Duration(days:7)))});
  await d.reference.delete();
 }
 Future<void> remove(DocumentReference ref) async { await ref.delete(); }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('सरकारी स्कीम Draft Box')),body:ListView(padding:const EdgeInsets.all(16),children:[
  FilledButton.icon(onPressed:busy?null:request,icon:const Icon(Icons.sync),label:const Text('सरकारी स्कीम अपडेट करो')),
  const Text('Draft आने में 15 मिनट तक लग सकते हैं। Gemini API Key केवल GitHub Secret में रहती है।'),
  if(status.isNotEmpty) Padding(padding:const EdgeInsets.all(8),child:Text(status)),
  const SizedBox(height:12),
  StreamBuilder(stream:db.collection('governmentSchemeRequests').orderBy('createdAt',descending:true).limit(4).snapshots(),builder:(c,s){if(!s.hasData)return const SizedBox.shrink();return Column(crossAxisAlignment:CrossAxisAlignment.start,children:s.data!.docs.map((d){final x=d.data();final errs=(x['sourceErrors'] as List?)??[];return Card(child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('वेबसाइट जाँच: ${x['status']??'queued'}'),if(errs.isEmpty&&x['status']=='completed')const Text('चारों वेबसाइटों से कोई connection error दर्ज नहीं हुआ।'),...errs.map((e)=>Text('उपलब्ध नहीं: ${e['domain']??''} — ${e['error']??''}',style:const TextStyle(color:Colors.red))) ])));}).toList());}),
  StreamBuilder(stream:db.collection('governmentSchemeDrafts').orderBy('createdAt',descending:true).snapshots(),builder:(c,s){
   if(s.hasError)return Text('Draft पढ़ने में त्रुटि: ${s.error}'); if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final docs=s.data!.docs; return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('Draft Box: ${docs.length} रिकॉर्ड',style:const TextStyle(fontWeight:FontWeight.bold)),
    ...docs.map((d){final x=d.data();final job=x['type']=='job';return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text((x['name']??'नाम उपलब्ध नहीं').toString(),style:const TextStyle(fontWeight:FontWeight.bold)),
     Text(job?'सरकारी नौकरी':'सरकारी योजना • ${x['category']??''}'),
     Text((x['benefit']??x['department']??'').toString()),
     if(job) Text('पद: ${x['posts']??'उल्लेख नहीं'} • पढ़ाई: ${x['education']??'उल्लेख नहीं'} • उम्र: ${x['age']??'उल्लेख नहीं'} • फीस: ${x['fee']??'उल्लेख नहीं'}'),
     Text('स्रोत: ${x['sourceUrl']??''}'),
     Wrap(children:[TextButton(onPressed:()=>launchUrl(Uri.parse(x['sourceUrl']),mode:LaunchMode.externalApplication),child:const Text('सरकारी स्रोत खोलें')),FilledButton(onPressed:()=>approve(d),child:const Text('मंज़ूर')),TextButton(onPressed:()=>remove(d.reference),child:const Text('हटाओ'))])
    ])));})
   ]);
  }),
 ]);
}
