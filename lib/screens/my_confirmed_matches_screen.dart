import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MyConfirmedMatchesScreen extends StatelessWidget {
  const MyConfirmedMatchesScreen({super.key});
  @override Widget build(BuildContext context){
    final uid=FirebaseAuth.instance.currentUser?.uid;
    final hi=Localizations.localeOf(context).languageCode!='en';
    if(uid==null)return Scaffold(appBar:AppBar(title:Text(hi?'मेरी पक्की डील':'My confirmed matches')),body:const Center(child:Text('Please sign in.')));
    return Scaffold(
      appBar:AppBar(title:Text(hi?'मेरी पक्की डील':'My confirmed matches')),
      body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream:FirebaseFirestore.instance.collection('confirmedMatches').where('partyUids',arrayContains:uid).snapshots(),
        builder:(context,snap){
          if(snap.hasError)return Center(child:Text(hi?'जानकारी लोड नहीं हुई।':'Could not load confirmed matches.'));
          if(!snap.hasData)return const Center(child:CircularProgressIndicator());
          if(snap.data!.docs.isEmpty)return Center(child:Text(hi?'अभी कोई डील पक्की नहीं हुई।':'No confirmed matches yet.'));
          return ListView.builder(padding:const EdgeInsets.all(12),itemCount:snap.data!.docs.length,itemBuilder:(context,i){
            final d=snap.data!.docs[i].data();
            final a=Map<String,dynamic>.from(d['partyA']??{}),b=Map<String,dynamic>.from(d['partyB']??{});
            final other=a['uid']==uid?b:a;
            final profile=Map<String,dynamic>.from(other['profile']??{});
            return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(d['serviceType']=='marriage'?(hi?'विवाह परिचय':'Marriage match'):(hi?'काम / सेवा डील':'Work / service match'),style:const TextStyle(fontWeight:FontWeight.w900,fontSize:17)),
              Text('${hi?'नाम':'Name'}: ${other['name']??'—'}'),
              SelectableText('${hi?'मोबाइल':'Phone'}: ${other['phone']??'—'}'),
              if((other['email']??'').toString().isNotEmpty)SelectableText('Email: ${other['email']}'),
              ...profile.entries.map((e)=>Text('${e.key}: ${e.value}')),
              const SizedBox(height:6),
              Text(hi?'यह संपर्क एडमिन द्वारा दोनों पक्षों की सहमति के बाद साझा किया गया है।':'Contact shared by admin after both parties consented.',style:const TextStyle(fontSize:12)),
            ])));
          });
        },
      ),
    );
  }
}
