import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';

class AdminWorkRegistryScreen extends StatelessWidget {
  const AdminWorkRegistryScreen({super.key});

  static const List<String> workCategories = [
    'Navigation & Screens',
    'Services & Service Modules',
    'Orders & Payments',
    'Firestore & Data',
    'Security & Access',
    'AI & Governance',
    'Admin Workflow & Draft Box',
    'Localization & Global Settings',
    'Notifications & Updates',
    'Backend & Cloudflare',
    'Android & Release',
    'Testing & Quality',
    'Documentation & Compliance',
    'Retention & Recovery',
    'General & Integration',
  ];

  String _category(Map<String, dynamic> d) {
    final title = (d['title'] ?? '').toString().toLowerCase();
    final paths = (d['sourcePaths'] as List? ?? []).join(' ').toLowerCase();
    if (title.contains('payment') || title.contains('upi') || title.contains('order') || title.contains('checkout') || title.contains('cart') || title.contains('billing') || title.contains('refund')) return workCategories[2];
    if (title.contains('trash') || title.contains('restore') || title.contains('retention') || title.contains('purge') || title.contains('deletion') || title.contains('archive')) return workCategories[13];
    if (title.contains('authentication') || title.contains('auth') || title.contains('owner') || title.contains('pin') || title.contains('biometric') || title.contains('security') || title.contains('permission') || title.contains('access gate')) return workCategories[4];
    if (title.contains('firestore') || title.contains('firebase') || title.contains('database') || title.contains('index') || title.contains('rules') || title.contains('data isolation')) return workCategories[3];
    if (title.contains('cloudflare') || title.contains('worker') || title.contains('migration') || title.contains('backend') || title.contains('api endpoint')) return workCategories[9];
    if (title.contains('android') || title.contains('gradle') || title.contains('keystore') || title.contains('apk') || title.contains('aab') || title.contains('release') || title.contains('play store')) return workCategories[10];
    if (title.contains('notification') || title.contains('push token') || title.contains('update system')) return workCategories[8];
    if (title.contains('localization') || title.contains('language') || title.contains('country') || title.contains('city') || title.contains('currency') || title.contains('world directory') || title.contains('locale')) return workCategories[7];
    if (title.contains('draft box') || title.contains('draft') || title.contains('admin workflow') || title.contains('admin panel') || title.contains('admin work registry') || title.contains('controller') || title.contains('diary')) return workCategories[6];
    if (title.contains('gemini') || title.contains('ai') || title.contains('governance') || title.contains('model') || title.contains('provider') || title.contains('handover') || title.contains('intelligence')) return workCategories[5];
    if (title.contains('test') || title.contains('coverage') || title.contains('quality') || title.contains('regression') || title.contains('github actions') || title.contains('workflow') || title.contains('ci/cd') || title.contains('pipeline')) return workCategories[11];
    if (title.contains('documentation') || title.contains('privacy policy') || title.contains('data safety') || title.contains('compliance') || title.contains('manual') || title.contains('play listing')) return workCategories[12];
    if (title.contains('seven service') || title.contains('service module') || title.contains('service coverage') || title.contains('service flow') || title.contains('service catalog') || title.contains('catalogue') || title.contains('food editor') || title.contains('dish') || title.contains('menu')) return workCategories[1];
    if (title.contains('navigation') || title.contains('routing') || title.contains('route') || title.contains('screen') || title.contains('widget') || title.contains('button') || title.contains('entry point')) return workCategories[0];
    if (paths.contains('/test/') || paths.contains('.github/workflows')) return workCategories[11];
    if (paths.contains('firestore') || paths.contains('firebase')) return workCategories[3];
    if (paths.contains('cloudflare') || paths.contains('worker')) return workCategories[9];
    if (paths.contains('android') || paths.contains('gradle')) return workCategories[10];
    if (paths.contains('/docs/') || paths.contains('privacy') || paths.contains('data_safety')) return workCategories[12];
    if (paths.contains('/lib/services/') || paths.contains('/lib/models/')) return workCategories[1];
    if (paths.contains('/lib/screens/') || paths.contains('/lib/widgets/')) return workCategories[0];
    return workCategories[14];
  }
  String _status(Map<String,dynamic> d) {
    final raw=(d['status']??'pending').toString();
    if(raw=='done' && (d['evidence'] is! String || (d['evidence'] as String).trim().isEmpty)) return 'pending';
    return raw;
  }
  String _label(String s)=>switch(s){'running'=>'चल रहा है','done'=>'हो गया','blocked'=>'अटका है',_=>'Pending'};
  int _days(Map<String,dynamic> d) {
    final t=d['firstBlockedAt'];
    return t is Timestamp?DateTime.now().difference(t.toDate()).inDays:0;
  }
  Future<void> _start(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final db=FirebaseFirestore.instance, task=doc.reference, control=db.collection('adminWorkRegistryControl').doc('current');
    try {
      final alreadyRunning=await db.collection('adminWorkRegistry').where('status',isEqualTo:'running').limit(1).get();
      if(alreadyRunning.docs.any((item)=>item.id!=doc.id)) throw StateError('पहले चल रहा कार्य पूरा/अटका दर्ज करें: ${alreadyRunning.docs.first.data()['title']??alreadyRunning.docs.first.id}');
      await db.runTransaction((tx) async {
        final lock=await tx.get(control), current=await tx.get(task);
        if(!current.exists) throw StateError('कार्य सूची से हट गया।');
        final active=(lock.data()?['activeTaskId']??'').toString();
        if(active.isNotEmpty && active!=doc.id) throw StateError('पहले चल रहा कार्य पूरा/रोकें: $active');
        final d=current.data()!;
        if((d['status']??'pending')=='running' && active!=doc.id) throw StateError('दूसरा कार्य पहले से running है।');
        if(d['permissionRequired']==true) {
          final approvals=await db.collection('adminAiPermissions').where('taskId',isEqualTo:doc.id).limit(20).get();
          if(!approvals.docs.any((item)=>item.data()['approved']==true)) throw StateError('इस काम की अनुमति अभी मंजूर नहीं है। पहले अनुमति स्क्रीन से मंजूरी लें।');
        }
        final attempts=List<Map<String,dynamic>>.from((d['attempts'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        attempts.add({'action':'start','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'admin'});
        tx.set(control,{'activeTaskId':doc.id,'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
        tx.update(task,{'status':'running','startedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'attempts':attempts.take(30).toList()});
      });
      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('एकमात्र सक्रिय कार्य शुरू हुआ।')));
    } catch(e) { if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().replaceFirst('Bad state: ','')))); }
  }
  Future<void> _finish(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final evidence=TextEditingController();
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('पूरा होने का सबूत'),
      content:TextField(controller:evidence,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'जाँचने योग्य प्रमाण / लिंक / test result',border:OutlineInputBorder())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,evidence.text.trim().length>=12),child:const Text('सबूत जमा करें'))]));
    if(accepted!=true){evidence.dispose();return;}
    try {
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if((lock.data()?['activeTaskId']??'')!=doc.id) throw StateError('यह कार्य Controller का सक्रिय कार्य नहीं है।');
        if(!current.exists || (current.data()?['status']??'')!='running') throw StateError('कार्य running स्थिति में नहीं है।');
        tx.update(doc.reference,{'status':'done','evidence':evidence.text.trim(),'completedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
        tx.set(control,{'activeTaskId':'','updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('सबूत सहित कार्य पूरा दर्ज हुआ। अब अगला कार्य शुरू हो सकता है।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
    evidence.dispose();
  }
  Future<void> _block(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final reason=TextEditingController(), tried=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('काम अटका है — विवरण'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:reason,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'ठीक कारण',border:OutlineInputBorder())),
        const SizedBox(height:10),TextField(controller:tried,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'आज क्या-क्या आज़माया',border:OutlineInputBorder()))])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,reason.text.trim().length>=8&&tried.text.trim().length>=8),child:const Text('अटका दर्ज करें'))]));
    if(ok!=true){reason.dispose();tried.dispose();return;}
    try{
      final d=doc.data(), oldReason=(d['reason']??'').toString(), repeat=(d['repeatReasonCount'] as num?)?.toInt()??0;
      final same=oldReason.trim().toLowerCase()==reason.text.trim().toLowerCase(), nextRepeat=same?repeat+1:0;
      var owner=(d['owner']??'Gemini').toString();
      if(nextRepeat>=2) owner=owner=='Gemini'?'रजिया':'Admin';
      final attempts=List<Map<String,dynamic>>.from((d['attempts'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
      attempts.add({'action':'blocked','reason':reason.text.trim(),'tried':tried.text.trim(),'date':DateTime.now().toIso8601String()});
      await doc.reference.update({'status':'blocked','reason':reason.text.trim(),'lastTriedAt':FieldValue.serverTimestamp(),
        'firstBlockedAt':d['firstBlockedAt']??FieldValue.serverTimestamp(),'repeatReasonCount':nextRepeat,
        'owner':owner,'attempts':attempts.take(30).toList(),'updatedAt':FieldValue.serverTimestamp()});
      final control=FirebaseFirestore.instance.collection('adminWorkRegistryControl').doc('current');
      await FirebaseFirestore.instance.runTransaction((tx)async{final s=await tx.get(control);if((s.data()?['activeTaskId']??'')==doc.id)tx.set(control,{'activeTaskId':'','updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));});
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('अटका दर्ज। बार-बार वही कारण आने पर जिम्मेदारी $owner को दी गई।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('दर्ज नहीं हुआ: $e')));}
    reason.dispose();tried.dispose();
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Row(children:[BrandEmblem(size:28),const SizedBox(width:8),const Expanded(child:Text('कार्य सूची और Controller'))])),
    body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:FirebaseFirestore.instance.collection('adminWorkRegistry').orderBy('updatedAt',descending:true).snapshots(),
      builder:(context,snapshot){
        if(snapshot.hasError)return Center(child:Padding(padding:const EdgeInsets.all(20),child:Text('कार्य सूची नहीं पढ़ी जा सकी: ${snapshot.error}')));
        if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
        final docs=snapshot.data!.docs;
        if(docs.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('पहला Repository Audit पूरा होने पर Gemini वास्तविक कार्य सूची यहाँ प्रकाशित करेगा।')));
        final running=docs.where((d)=>_status(d.data())=='running').toList();
        return ListView(padding:const EdgeInsets.all(12),children:[
          Text('कुल ${docs.length} कार्य • Gemini: ${docs.where((d)=>d.data()['owner']=='Gemini').length} • रजिया: ${docs.where((d)=>d.data()['owner']=='रजिया').length} • Admin: ${docs.where((d)=>d.data()['owner']=='Admin').length}',style:const TextStyle(fontWeight:FontWeight.w900)),
          if(running.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text('Controller: अभी केवल “${running.first.data()['title']}” चल रहा है।',style:const TextStyle(fontWeight:FontWeight.w800))),
          for(final doc in docs) _taskCard(context,doc),
        ]);
      }),
  );
  Widget _taskCard(BuildContext context,QueryDocumentSnapshot<Map<String,dynamic>> doc){
    final d=doc.data(), status=_status(d), owner=(d['owner']??'Admin').toString(), reason=(d['reason']??'').toString(), evidence=(d['evidence']??'').toString();
    final paths=(d['sourcePaths'] as List? ?? []).map((e)=>e.toString()).join(', ');
    return Card(child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text((d['title']??doc.id).toString(),style:const TextStyle(fontWeight:FontWeight.w900)),
      const SizedBox(height:4),Text('खाना: ${_category(d)} • जिम्मेदार: $owner • ${_label(status)} • प्राथमिकता: ${d['priority']??'medium'}'),
      Text('Task ID: ${doc.id}',style:const TextStyle(fontSize:10)),
      if((d['details']??'').toString().isNotEmpty)Text((d['details']??'').toString()),
      if(paths.isNotEmpty)Text('स्रोत: $paths',style:const TextStyle(fontSize:11)),
      if(reason.isNotEmpty)Text('कारण: $reason'),
      if(status=='blocked')Text('अटका: ${_days(d)} दिन • दोहराया कारण: ${d['repeatReasonCount']??0} • प्रयास: ${(d['attempts'] as List? ?? []).length}'),
      for(final attempt in (d['attempts'] as List? ?? []).whereType<Map>().toList().reversed.take(3))
        Text('प्रयास: ${attempt['action']??''} • ${attempt['date']??attempt['at']??''}${attempt['tried']==null?'':' • आज़माया: ${attempt['tried']}'}',style:const TextStyle(fontSize:11)),
      if(evidence.isNotEmpty)Text('सबूत: $evidence'),
      if(d['permissionRequired']==true)const Text('इस काम के लिए Admin अनुमति जरूरी है।'),
      Wrap(spacing:8,children:[
        if(status=='pending'||status=='blocked')OutlinedButton(onPressed:()=>_start(context,doc),child:const Text('एक काम शुरू करें')),
        if(status=='running')FilledButton(onPressed:()=>_finish(context,doc),child:const Text('सबूत देकर पूरा करें')),
        if(status=='running'||status=='blocked')TextButton(onPressed:()=>_block(context,doc),child:const Text('अटका दर्ज करें')),
      ]),
    ])));
  }
}
