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
  String _labelFor(String s, bool english) => english
      ? switch(s){'running'=>'Running','done'=>'Completed','blocked'=>'Blocked',_=>'Pending'}
      : switch(s){'running'=>'चल रहा है','done'=>'हो गया','blocked'=>'अटका है',_=>'बाकी है'};
  String _priorityLabelFor(dynamic value, bool english) => english
      ? switch((value??'medium').toString()){'high'=>'High','medium'=>'Medium','low'=>'Low',_=>'Medium'}
      : switch((value??'medium').toString()){'high'=>'बहुत जरूरी','medium'=>'सामान्य','low'=>'कम जरूरी',_=>'सामान्य'};
  bool _isInternalPath(String value) => RegExp(r'(^|[\\s])(?:lib|test|scripts|docs|cloudflare)/|\\.(?:dart|js|yaml|json|mjs)\\b').hasMatch(value);
  String _titleFor(Map<String,dynamic> d, bool english) {
    final value = (english ? (d['titleEn']??d['title']??'Work') : (d['titleHi']??d['simpleTitle']??_simpleTitle(d))).toString();
    return _isInternalPath(value) ? (english ? 'Work item' : 'काम') : value;
  }
  String _simpleTitle(Map<String,dynamic> d) {
    final supplied=(d['titleHi']??d['simpleTitle']??'').toString().trim();
    if(supplied.isNotEmpty)return supplied;
    var title=(d['title']??'काम').toString();
    const words={'Verify':'जाँचें','verification':'जाँच','Review':'समीक्षा','review':'समीक्षा','Update':'सुधारें','update':'सुधार','Create':'बनाएँ','create':'बनाना','Add':'जोड़ें','add':'जोड़ना','Fix':'ठीक करें','fix':'ठीक करना','Check':'जाँचें','check':'जाँच','Test':'परीक्षण','test':'परीक्षण','screen':'स्क्रीन','Screen':'स्क्रीन','service':'सेवा','Service':'सेवा','workflow':'काम का तरीका','Workflow':'काम का तरीका','backup':'बैकअप','Backup':'बैकअप','security':'सुरक्षा','Security':'सुरक्षा','rules':'नियम','Rules':'नियम','notification':'सूचना','Notification':'सूचना','payment':'भुगतान','Payment':'भुगतान','order':'ऑर्डर','Order':'ऑर्डर','navigation':'रास्ता','Navigation':'रास्ता'};
    for(final entry in words.entries){title=title.replaceAll(entry.key,entry.value);}
    return title;
  }
  String _workKey(Map<String,dynamic> d,String id) {
    final explicit=(d['duplicateGroupId']??d['workGroupId']??d['canonicalWorkId']??'').toString().trim();
    if(explicit.isNotEmpty)return 'group:$explicit';
    final title=(d['title']??'').toString().toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f]+'),' ').trim();
    return title.isEmpty?'record:$id':'title:$title';
  }
  int _days(Map<String,dynamic> d) {
    final t=d['firstBlockedAt'];
    return t is Timestamp?DateTime.now().difference(t.toDate()).inDays:0;
  }
  Future<void> _start(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final db=FirebaseFirestore.instance, task=doc.reference, control=db.collection('adminWorkRegistryControl').doc('current');
    try {
      final alreadyRunning=await db.collection('adminWorkRegistry').where('status',isEqualTo:'running').limit(1).get();
      if(alreadyRunning.docs.any((item)=>item.id!=doc.id)) throw StateError(english?'Finish or mark the current task blocked before starting another.':'पहले चल रहा काम पूरा करें या अटका दर्ज करें।');
      await db.runTransaction((tx) async {
        final lock=await tx.get(control), current=await tx.get(task);
        if(!current.exists) throw StateError(english?'This task is no longer available.':'यह काम अभी उपलब्ध नहीं है।');
        final active=(lock.data()?['activeTaskId']??'').toString();
        if(active.isNotEmpty && active!=doc.id) throw StateError(english?'Finish or stop the active task first.':'पहले चल रहा काम पूरा करें या रोकें।');
        final d=current.data()!;
        if((d['status']??'pending')=='running' && active!=doc.id) throw StateError(english?'Another task is already running.':'दूसरा काम पहले से चल रहा है।');
        if(d['permissionRequired']==true) {
          final approvals=await db.collection('adminAiPermissions').where('taskId',isEqualTo:doc.id).limit(20).get();
          if(!approvals.docs.any((item)=>item.data()['approved']==true)) throw StateError(english?'Approval is required before this task can start.':'यह काम शुरू करने से पहले अनुमति मंजूर होना जरूरी है।');
        }
        final attempts=List<Map<String,dynamic>>.from((d['attempts'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        attempts.add({'action':'start','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'admin'});
        tx.set(control,{'activeTaskId':doc.id,'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
        tx.update(task,{'status':'running','startedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'attempts':attempts.take(30).toList()});
      });
      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'The task has started.':'काम शुरू हो गया है।')));
    } catch(e) { if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Could not start the task. Check its status and approval.':'काम शुरू नहीं हुआ। उसकी स्थिति और अनुमति जाँचें।'))); }
  }
  Future<void> _finish(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final evidence=TextEditingController();
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Proof of completion':'पूरा होने का सबूत'),
      content:TextField(controller:evidence,minLines:3,maxLines:6,decoration:InputDecoration(labelText:english?'Verifiable proof / link / test result':'जाँचने योग्य प्रमाण / लिंक / परीक्षण परिणाम',border:const OutlineInputBorder())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,evidence.text.trim().length>=12),child:Text(english?'Submit proof':'सबूत जमा करें'))]));
    if(accepted!=true){evidence.dispose();return;}
    try {
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if((lock.data()?['activeTaskId']??'')!=doc.id) throw StateError(english?'This is not the active task.':'यह अभी चल रहा काम नहीं है।');
        if(!current.exists || (current.data()?['status']??'')!='running') throw StateError(english?'The task is not in the running state.':'काम अभी चलने की स्थिति में नहीं है।');
        tx.update(doc.reference,{'status':'done','evidence':evidence.text.trim(),'completedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
        tx.set(control,{'activeTaskId':'','updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Completion was saved with proof. The next task can start.':'प्रमाण सहित काम पूरा दर्ज हुआ। अब अगला काम शुरू हो सकता है।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Could not save completion. Please try again.':'काम पूरा दर्ज नहीं हुआ। कृपया दोबारा प्रयास करें।')));}
    evidence.dispose();
  }
  Future<void> _block(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final reason=TextEditingController(), tried=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Task blocked — details':'काम अटका है — विवरण'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:reason,minLines:2,maxLines:4,decoration:InputDecoration(labelText:english?'Exact reason':'ठीक कारण',border:const OutlineInputBorder())),
        const SizedBox(height:10),TextField(controller:tried,minLines:2,maxLines:4,decoration:InputDecoration(labelText:english?'What was tried today':'आज क्या-क्या आज़माया',border:const OutlineInputBorder()))])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,reason.text.trim().length>=8&&tried.text.trim().length>=8),child:Text(english?'Mark blocked':'अटका दर्ज करें'))]));
    if(ok!=true){reason.dispose();tried.dispose();return;}
    try{
      final d=doc.data(), oldReason=(d['reason']??'').toString(), repeat=(d['repeatReasonCount'] as num?)?.toInt()??0;
      final same=oldReason.trim().toLowerCase()==reason.text.trim().toLowerCase(), nextRepeat=same?repeat+1:0;
      final attempts=List<Map<String,dynamic>>.from((d['attempts'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
      attempts.add({'action':'blocked','reason':reason.text.trim(),'tried':tried.text.trim(),'date':DateTime.now().toIso8601String()});
      await doc.reference.update({'status':'blocked','reason':reason.text.trim(),'lastTriedAt':FieldValue.serverTimestamp(),
        'firstBlockedAt':d['firstBlockedAt']??FieldValue.serverTimestamp(),'repeatReasonCount':nextRepeat,
        'attempts':attempts.take(30).toList(),'updatedAt':FieldValue.serverTimestamp()});
      final control=FirebaseFirestore.instance.collection('adminWorkRegistryControl').doc('current');
      await FirebaseFirestore.instance.runTransaction((tx)async{final s=await tx.get(control);if((s.data()?['activeTaskId']??'')==doc.id)tx.set(control,{'activeTaskId':'','updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));});
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Task marked blocked. Ownership was not changed.':'काम अटका दर्ज हुआ। जिम्मेदारी नहीं बदली गई।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Could not save the blocked status. Please try again.':'अटका हुआ दर्ज नहीं हुआ। कृपया दोबारा प्रयास करें।')));}
    reason.dispose();tried.dispose();
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Row(children:[BrandEmblem(size:28),const SizedBox(width:8),Expanded(child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Work List' : 'काम की सूची'))])),
    body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:FirebaseFirestore.instance.collection('adminWorkRegistry').orderBy('updatedAt',descending:true).snapshots(),
      builder:(context,snapshot){
        if(snapshot.hasError)return Center(child:Padding(padding:const EdgeInsets.all(20),child:Text('कार्य सूची नहीं पढ़ी जा सकी: ${snapshot.error}')));
        if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
        final docs=snapshot.data!.docs;
        if(docs.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('Gemini की पहली जाँच पूरी होने पर असली काम यहाँ दिखेंगे।')));
        final uniqueByKey=<String,QueryDocumentSnapshot<Map<String,dynamic>>>{};
        for(final doc in docs){uniqueByKey.putIfAbsent(_workKey(doc.data(),doc.id),()=>doc);}
        final actual=uniqueByKey.values.toList();
        int rank(Map<String,dynamic> d) => switch((d['priority']??'medium').toString()){'high'=>0,'medium'=>1,'low'=>2,_=>1};
        int sequence(Map<String,dynamic> d) => (d['sequence'] as num?)?.toInt() ?? (d['order'] as num?)?.toInt() ?? (d['sortOrder'] as num?)?.toInt() ?? 0;
        int created(Map<String,dynamic> d) {
          final value=d['createdAt'];
          if(value is Timestamp) return value.millisecondsSinceEpoch;
          if(value is DateTime) return value.millisecondsSinceEpoch;
          return 0;
        }
        actual.sort((a,b){
          final ad=a.data(), bd=b.data();
          final priority=rank(ad).compareTo(rank(bd));
          if(priority!=0)return priority;
          final aSequence=sequence(ad), bSequence=sequence(bd);
          if(aSequence>0 && bSequence>0 && aSequence!=bSequence)return aSequence.compareTo(bSequence);
          return created(ad).compareTo(created(bd));
        });
        final running=actual.where((d)=>_status(d.data())=='running').toList();
        final countFor=(String owner)=>actual.where((d)=>(d.data()['owner']??'Admin')==owner).length;
        return ListView(padding:const EdgeInsets.all(12),children:[
          Text(Localizations.localeOf(context).languageCode == 'en'
            ? 'Actual work ${actual.length} • Gemini: ${countFor('Gemini')} • Razia: ${countFor('रजिया')} • Admin: ${countFor('Admin')}'
            : 'कुल असली काम ${actual.length} • जेमिनी: ${countFor('Gemini')} • रजिया: ${countFor('रजिया')} • एडमिन: ${countFor('Admin')}',style:const TextStyle(fontWeight:FontWeight.w900)),
          if(running.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(Localizations.localeOf(context).languageCode == 'en' ? 'Only “${_titleFor(running.first.data(),true)}” is running.' : 'अभी केवल “${_titleFor(running.first.data(),false)}” काम चल रहा है।',style:const TextStyle(fontWeight:FontWeight.w800))),
          for(var i=0;i<actual.length;i++) _taskCard(context,actual[i],i+1),
        ]);
      }),
  );
  Widget _taskCard(BuildContext context,QueryDocumentSnapshot<Map<String,dynamic>> doc,int order){
    final d=doc.data(), status=_status(d), owner=(d['owner']??'Admin').toString(), reason=(d['reason']??'').toString(), evidence=(d['evidence']??'').toString();
    final english=Localizations.localeOf(context).languageCode == 'en';
    final ownerDisplay=english ? (owner=='रजिया'?'Razia':owner=='Admin'?'Admin':'Gemini') : (owner=='Gemini'?'जेमिनी':owner=='Admin'?'एडमिन':'रजिया');
    final rawMethod=(d['howTo']??d['method']??d['steps']??'').toString().trim();
    final rawAppPath=(d['appPath']??d['navigationPath']??'').toString().trim();
    final rawOwnerReason=(d['ownerReason']??d['assignmentReason']??'').toString().trim();
    final rawDetails=(english ? d['detailsEn'] : d['detailsHi'])?.toString().trim() ?? '';
    final method=_isInternalPath(rawMethod)?'':rawMethod;
    final appPath=_isInternalPath(rawAppPath)?'':rawAppPath;
    final ownerReason=_isInternalPath(rawOwnerReason)?'':rawOwnerReason;
    final details=_isInternalPath(rawDetails)?'':rawDetails;
    return Card(child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text((english?'Order ':'क्रम ')+order.toString()+' • '+_titleFor(d,english),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w900)),
      const SizedBox(height:4),Text((english?'Owner: ':'जिम्मेदार: ')+ownerDisplay+' • '+_labelFor(status,english)+' • '+(english?'Priority: ':'जरूरी: ')+_priorityLabelFor(d['priority'],english)),
      ExpansionTile(
        tilePadding:EdgeInsets.zero,childrenPadding:const EdgeInsets.only(bottom:8),
        title:Text(english?'Full work details':'काम का पूरा विवरण',style:const TextStyle(fontSize:12)),
        children:[
          if(details.isNotEmpty)Text(details) else Text(english?'Description in this language is not recorded.':'इस भाषा में काम का विवरण अभी दर्ज नहीं है।'),
          if(method.isNotEmpty)Text((english?'Method: ':'तरीका: ')+method) else Text(english?'Method is not recorded.':'काम करने का तरीका अभी दर्ज नहीं है।'),
          if(appPath.isNotEmpty)Text((english?'In-app route: ':'ऐप में रास्ता: ')+appPath) else Text(english?'Exact in-app route is not recorded.':'ऐप में सही रास्ता अभी दर्ज नहीं है।'),
          if(ownerReason.isNotEmpty)Text((english?'Owner reason: ':'जिम्मेदारी का कारण: ')+ownerReason) else Text(english?'Owner assignment reason is not recorded.':'जिम्मेदारी देने का कारण अभी दर्ज नहीं है।'),
        ],
      ),
      if(reason.isNotEmpty)Text((english?'Reason: ':'कारण: ')+reason),
      if(status=='blocked')Text(english ? 'Blocked: ${_days(d)} days • repeated reason: ${d['repeatReasonCount']??0} • attempts: ${(d['attempts'] as List? ?? []).length}' : 'अटका: ${_days(d)} दिन • दोहराया कारण: ${d['repeatReasonCount']??0} • प्रयास: ${(d['attempts'] as List? ?? []).length}'),
      for(final attempt in (d['attempts'] as List? ?? []).whereType<Map>().toList().reversed.take(3))
        Text(english ? 'Attempt: ${attempt['action']??''} • ${attempt['date']??attempt['at']??''}${attempt['tried']==null?'':' • tried: ${attempt['tried']}'}' : 'प्रयास: ${attempt['action']??''} • ${attempt['date']??attempt['at']??''}${attempt['tried']==null?'':' • आज़माया: ${attempt['tried']}'}',style:const TextStyle(fontSize:11)),
      if(evidence.isNotEmpty)Text('सबूत: $evidence'),
      if(d['permissionRequired']==true)const Text('इस काम के लिए Admin अनुमति जरूरी है।'),
      Wrap(spacing:8,children:[
        if(status=='pending'||status=='blocked')OutlinedButton(onPressed:()=>_start(context,doc),child:Text(english?'Start one task':'एक काम शुरू करें')),
        if(status=='running')FilledButton(onPressed:()=>_finish(context,doc),child:Text(english?'Complete with evidence':'सबूत देकर पूरा करें')),
        if(status=='running'||status=='blocked')TextButton(onPressed:()=>_block(context,doc),child:Text(english?'Mark blocked':'अटका दर्ज करें')),
      ]),
    ])));
  }
}
