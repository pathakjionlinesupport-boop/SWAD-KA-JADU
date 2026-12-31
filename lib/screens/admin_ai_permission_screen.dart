import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';

class AdminAiPermissionScreen extends StatelessWidget {
  const AdminAiPermissionScreen({super.key});

  Future<void> _request(BuildContext context) async {
    final permission=TextEditingController(),purpose=TextEditingController(),risk=TextEditingController(),alternative=TextEditingController(),taskId=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('नई अनुमति का अनुरोध'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final entry in <(String,TextEditingController)>[('काम / अनुमति',permission),('क्यों जरूरी है',purpose),('खतरा क्या है',risk),('दूसरा सुरक्षित रास्ता',alternative),('Work Registry Task ID (वैकल्पिक)',taskId)])
          Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:entry.$2,minLines:1,maxLines:3,decoration:InputDecoration(labelText:entry.$1,border:const OutlineInputBorder()))),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,permission.text.trim().isNotEmpty&&purpose.text.trim().isNotEmpty&&risk.text.trim().isNotEmpty&&alternative.text.trim().isNotEmpty),child:const Text('अनुमति माँगें'))]));
    if(ok==true){
      final ref=FirebaseFirestore.instance.collection('adminAiPermissions').doc();
      await ref.set({'permissionId':ref.id,'permission':permission.text.trim(),'purpose':purpose.text.trim(),'risk':risk.text.trim(),'alternative':alternative.text.trim(),
        'taskId':taskId.text.trim(),'approved':false,'decision':'pending','approvedAt':null,'approvedBy':null,'createdAt':FieldValue.serverTimestamp(),'requestedBy':FirebaseAuth.instance.currentUser?.uid??''});
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('अनुमति अनुरोध दर्ज हुआ। मंजूरी तक संबंधित काम शुरू नहीं होगा।')));
    }
    permission.dispose();purpose.dispose();risk.dispose();alternative.dispose();taskId.dispose();
  }

  Future<void> _approve(BuildContext context,QueryDocumentSnapshot<Map<String,dynamic>> doc,bool approved) async {
    await doc.reference.update({'approved':approved,'decision':approved?'approved':'rejected','approvedAt':FieldValue.serverTimestamp(),'approvedBy':FirebaseAuth.instance.currentUser?.uid??''});
    if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(approved?'आपकी मंजूरी दर्ज हुई।':'अनुमति अस्वीकार दर्ज हुई।')));
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Row(children:[BrandEmblem(size:28),const SizedBox(width:8),const Expanded(child:Text('अनुमति और Admin मंजूरी'))])),
    floatingActionButton:FloatingActionButton.extended(onPressed:()=>_request(context),icon:const Icon(Icons.add),label:const Text('अनुमति माँगें')),
    body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:FirebaseFirestore.instance.collection('adminAiPermissions').orderBy('createdAt',descending:true).snapshots(),
      builder:(context,snapshot){
        if(snapshot.hasError)return Center(child:Text('अनुमति सूची नहीं पढ़ी जा सकी: ${snapshot.error}'));
        if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
        if(snapshot.data!.docs.isEmpty)return const Center(child:Text('अभी कोई अनुमति अनुरोध नहीं है।'));
        return ListView(padding:const EdgeInsets.all(12),children:[
          const Text('आपकी स्पष्ट मंजूरी के बिना संबंधित अनुमति वाला काम Controller शुरू नहीं करेगा। हर निर्णय Firestore में दर्ज रहेगा।',style:TextStyle(fontWeight:FontWeight.w800)),
          for(final doc in snapshot.data!.docs)Builder(builder:(context){
            final d=doc.data(),approved=d['approved']==true;
            return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text((d['permission']??'अनुमति').toString(),style:const TextStyle(fontWeight:FontWeight.w900)),
              Text('क्यों: ${d['purpose']??''}'),Text('खतरा: ${d['risk']??''}'),Text('दूसरा रास्ता: ${d['alternative']??''}'),
              if((d['taskId']??'').toString().isNotEmpty)Text('कार्य ID: ${d['taskId']}'),
              Text('स्थिति: ${d['decision']??(approved?'approved':'pending')}'),
              if((d['decision']??'pending')=='pending')Wrap(children:[
                FilledButton(onPressed:()=>_approve(context,doc,true),child:const Text('मैं मंजूर करता हूँ')),
                const SizedBox(width:8),TextButton(onPressed:()=>_approve(context,doc,false),child:const Text('अस्वीकार')),
              ]),
              if(approved)Text('मंजूरी दिनांक: ${(d['approvedAt'] as Timestamp?)?.toDate()??'दर्ज'} • Admin UID: ${d['approvedBy']??''}'),
            ])));
          }),
        ]);
      }),
  );
}
