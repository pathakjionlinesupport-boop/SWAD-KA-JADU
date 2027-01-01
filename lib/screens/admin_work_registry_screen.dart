import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/admin_draft_store.dart';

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
      ? switch(s){'running'=>'Running','partial'=>'Partly done','done'=>'Completed','blocked'=>'Blocked','cancelled'=>'Cancelled',_=>'Pending'}
      : switch(s){'running'=>'चल रहा है','partial'=>'आधा हुआ','done'=>'हो गया','blocked'=>'अटका है','cancelled'=>'रद्द / समाप्त',_=>'बाकी है'};
  String _priorityLabelFor(dynamic value, bool english) => english
      ? switch((value??'medium').toString()){'high'=>'High','medium'=>'Medium','low'=>'Low',_=>'Medium'}
      : switch((value??'medium').toString()){'high'=>'बहुत जरूरी','medium'=>'सामान्य','low'=>'कम जरूरी',_=>'सामान्य'};
  bool _isInternalPath(String value) => RegExp(r'(^|[\s])(?:lib|test|scripts|docs|cloudflare)/|\.(?:dart|js|yaml|json|mjs)\b').hasMatch(value);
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
      final initial = doc.data();
      final owner = (initial['owner'] ?? 'Admin').toString();
      final rawSourcePaths = initial['sourcePaths'] as List? ?? [];
      final approvedSourcePaths = rawSourcePaths.whereType<String>().toList();
      if (owner == 'Gemini' &&
          (approvedSourcePaths.isEmpty || approvedSourcePaths.length > 30 ||
           rawSourcePaths.length != approvedSourcePaths.length)) {
        throw StateError('Gemini Sandbox के लिए 1 से 30 स्वीकृत फाइलें जरूरी हैं।');
      }
      if (owner == 'Gemini' &&
          ((initial['branch'] ?? '').toString().trim().isEmpty ||
           (initial['agentSafeInstruction'] ?? '').toString().trim().isEmpty)) {
        final branchController = TextEditingController(text: (initial['branch'] ?? '').toString());
        final instructionController = TextEditingController(text: (initial['agentSafeInstruction'] ?? '').toString());
        final scope = await showDialog<Map<String, String>>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Gemini Sandbox की सुरक्षित सीमा'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('इस Task की स्वीकृत ${approvedSourcePaths.length} फाइलें ही Sandbox में जाएँगी। निजी विवरण, Manual Setting और Secrets नहीं भेजे जाएँगे।'),
                const SizedBox(height: 12),
                TextField(
                  controller: branchController,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Task Branch',
                    hintText: 'fix/rule27-work-registry-recovery',
                  ),
                ),
                TextField(
                  controller: instructionController,
                  maxLength: 2000,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'बाहरी Agent के लिए सुरक्षित निर्देश',
                    helperText: 'केवल काम का निर्देश लिखें। ग्राहक/Admin निजी जानकारी, Manual Setting, Registry रिकॉर्ड या Secret न लिखें।',
                  ),
                ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द')),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, {
                  'branch': branchController.text.trim(),
                  'instruction': instructionController.text.trim(),
                }),
                child: const Text('सुरक्षित सीमा सेव करें'),
              ),
            ],
          ),
        );
        branchController.dispose();
        instructionController.dispose();
        if (scope == null) return;
        final taskBranch = scope['branch'] ?? '';
        final safeInstruction = scope['instruction'] ?? '';
        final validBranch = RegExp(r'^[A-Za-z0-9._/-]{1,120}$').hasMatch(taskBranch);
        final hasPrivateContent = RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}|\+?\d[\d\s().-]{8,}\d|\b\d{12}\b|\b(?:otp|pin|password|api key|secret|token)\s*[:=]\s*\S+|\b(?:sk-[A-Za-z0-9]{16,}|AIza[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,})\b', caseSensitive: false).hasMatch(safeInstruction);
        if (taskBranch.isEmpty || taskBranch == 'main' || !validBranch ||
            safeInstruction.isEmpty || safeInstruction.length > 2000 || hasPrivateContent) {
          throw StateError('Task Branch या सुरक्षित निर्देश अमान्य है। निजी जानकारी हटाकर सही सीमा सेव करें।');
        }
        await task.update({
          'branch': taskBranch,
          'agentSafeInstruction': safeInstruction,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final scopeCheck = await task.get();
        if (scopeCheck.data()?['branch'] != taskBranch ||
            scopeCheck.data()?['agentSafeInstruction'] != safeInstruction) {
          throw StateError('Sandbox की सुरक्षित सीमा Firestore से दोबारा पढ़कर सत्यापित नहीं हुई।');
        }
      }
      if (initial['permissionRequired'] == true) {
        final taskId = doc.id;
        final ruleId = (initial['requiredRuleId'] ?? 'RULE_DETAILS_MISSING').toString();
        final ruleText = (initial['requiredRuleText'] ?? 'इस Task में वास्तविक नियम ID/Text दर्ज नहीं है; Admin को पहले स्पष्ट करना होगा।').toString();
        final reason = (initial['permissionReason'] ?? initial['reason'] ?? 'काम लागू नियम से टकरा रहा है; इसलिए सुरक्षित रूप से रोक दिया गया।').toString();
        final purpose = (initial['permissionPurpose'] ?? initial['details'] ?? initial['title'] ?? 'उसी Task को नियम के अनुसार आगे बढ़ाना।').toString();
        final risk = (initial['permissionRisk'] ?? initial['risk'] ?? 'Admin की अनुमति के बिना आगे बढ़ने पर नियम उल्लंघन हो सकता है।').toString();
        final alternative = (initial['permissionAlternative'] ?? 'दूसरा विकल्प चुनकर बिना अनुमति नियम-संगत तरीका खोजें।').toString();
        final draftId = 'rule_block_$taskId';
        final store = AdminDraftStore.instance;
        final existing = (await store.load()).where((draft) => draft.id == draftId).toList();
        if (existing.isEmpty) {
          await store.add(AdminDraft(
            id: draftId,
            title: 'नियम रुकावट — $ruleId',
            details: 'नियम: $ruleId — $ruleText\n\nकाम क्यों रुका: $reason\n\nपरमिशन देने से क्या होगा: $purpose\n\nजोखिम: $risk\n\nबिना अनुमति विकल्प: $alternative\n\nTask ID: $taskId',
            category: 'नियम अनुमति',
            cost: '0',
            costType: 'मुफ्त',
            createdAt: DateTime.now(),
            agentName: 'Gemini',
            actionPayload: {
              'type': 'approve_rule_block_permission',
              'taskId': taskId,
              'ruleId': ruleId,
              'ruleText': ruleText.length > 300 ? ruleText.substring(0, 300) : ruleText,
              'purpose': purpose.length > 1000 ? purpose.substring(0, 1000) : purpose,
              'risk': risk.length > 1000 ? risk.substring(0, 1000) : risk,
              'alternative': alternative.length > 1000 ? alternative.substring(0, 1000) : alternative,
            },
          ));
        }
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(english ? 'Rule-blocked Task card was added to Draft Box.' : 'नियम रुकावट का कार्ड Draft Box में आ गया है।')),
        );
        return;
      }
      final sameOwner=await db.collection('adminWorkRegistry').where('owner',isEqualTo:owner).where('status',isEqualTo:'running').limit(5).get();
      if(sameOwner.docs.any((item)=>item.id!=doc.id)) throw StateError(english?'This employee already has an open task.':'इस कर्मचारी का एक काम पहले से खुला है।');
      final latestCheckpoint=await task.collection('checkpoints').orderBy('sequence',descending:true).limit(1).get();
      await db.runTransaction((tx) async {
        final lock=await tx.get(control), current=await tx.get(task);
        if(!current.exists) throw StateError(english?'This task is no longer available.':'यह काम अब उपलब्ध नहीं है।');
        final d=current.data()!, assigned=(d['owner']??'Admin').toString();
        final lockData=lock.data()??{};
        final active=Map<String,dynamic>.from(lockData['activeTaskIds'] as Map? ?? {});
        final legacyActive=(lockData['activeTaskId']??'').toString();
        if(active.isEmpty && legacyActive.isNotEmpty) active['Admin']=legacyActive;
        if(active.isNotEmpty && !active.values.any((value)=>value==doc.id)) {
          throw StateError(english?'Another task is already active. Finish or checkpoint it before starting this task.':'दूसरा काम पहले से सक्रिय है। नया काम शुरू करने से पहले उसे पूरा या Checkpoint करके रोकें।');
        }
        if(d['permissionRequired']==true) {
          final approvals=await db.collection('adminAiPermissions').where('taskId',isEqualTo:doc.id).limit(20).get();
          if(!approvals.docs.any((item)=>item.data()['approved']==true)) throw StateError(english?'Approval is required before this task can start.':'यह काम शुरू करने से पहले अनुमति मंजूर होना जरूरी है।');
        }
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'फाइल खोली','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'काम शुरू या दोबारा शुरू किया'});
        active
          ..clear()
          ..[assigned]=doc.id;
        final resumed=latestCheckpoint.docs.isNotEmpty;
        if(resumed) {
          final checkpoint=latestCheckpoint.docs.first.data();
          history.add({'action':'Checkpoint से दोबारा शुरू','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'पिछला सुरक्षित Checkpoint पढ़ा गया','checkpointId':latestCheckpoint.docs.first.id,'nextStep':checkpoint['nextStep']??''});
        }
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
        tx.update(task,{'status':'running','fileOpen':true,'evidence':FieldValue.delete(),'completedAt':FieldValue.delete(),'startedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history,'sandboxPendingBuild':FieldValue.delete(),
          if(resumed) 'progressNote':latestCheckpoint.docs.first.data()['nextStep']??d['progressNote']??''});
      });
      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'The same task file has been opened.':'काम की वही फाइल खोल दी गई है।')));
    } catch(e) { if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Could not open the task file: $e':'काम की फाइल नहीं खुली: $e'))); }
  }
  Future<void> _closePartial(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final note=TextEditingController(text:(doc.data()['progressNote']??'').toString());
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Close file and keep progress':'फाइल बंद करें, अधूरा काम सुरक्षित रखें'),
      content:TextField(controller:note,minLines:2,maxLines:5,decoration:InputDecoration(labelText:english?'What was added / remaining':'क्या जुड़ा और क्या बाकी है',border:const OutlineInputBorder())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(english?'Close file':'फाइल बंद करें'))]));
    if(accepted!=true){note.dispose();return;}
    try{
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if(!current.exists)throw StateError('काम उपलब्ध नहीं है।');
        final d=current.data()!, owner=(d['owner']??'Admin').toString();
        final active=Map<String,dynamic>.from(lock.data()?['activeTaskIds'] as Map? ?? {});
        if(!active.values.any((value)=>value==doc.id))throw StateError('यह Task वैश्विक लॉक में सक्रिय नहीं है।');
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'फाइल बंद की','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'अभी के लिए काम रोका','जुड़ी जानकारी':note.text.trim()});
        active.removeWhere((key,value)=>value==doc.id);
        final sequence=history.length;
        final checkpointRef=doc.reference.collection('checkpoints').doc('cp-${sequence.toString().padLeft(6,'0')}');
        tx.set(checkpointRef,{'taskId':doc.id,'sequence':sequence,'summary':note.text.trim(),'nextStep':note.text.trim(),
          'filesChanged':List<String>.from(d['sourcePaths'] as List? ?? []),'testsPassed':<String>[],'testsFailed':<String>[],
          'buildNumber':'unknown','buildStatus':'not-run','lastError':'','currentAgent':owner,'nextAgent':'pending-availability',
          'createdAt':FieldValue.serverTimestamp()});
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
        final progress=(d['progressPercent'] as num?)?.toInt()??0;
        tx.update(doc.reference,{'fileOpen':false,'status':progress>0?'partial':'pending','progressNote':note.text.trim(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'File closed; progress was kept.':'फाइल बंद हुई; अधूरा काम सुरक्षित है।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('फाइल बंद नहीं हुई: $e')));}
    note.dispose();
  }
  Future<void> _finish(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final evidence=TextEditingController();
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Proof of completion':'पूरा होने का विवरण'),
      content:TextField(controller:evidence,minLines:3,maxLines:6,decoration:InputDecoration(labelText:english?'What was completed':'क्या-क्या पूरा हुआ',border:const OutlineInputBorder())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,evidence.text.trim().length>=3),child:Text(english?'Submit':'पूरा दर्ज करें'))]));
    if(accepted!=true){evidence.dispose();return;}
    try {
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if(!current.exists)throw StateError('काम उपलब्ध नहीं है।');
        final d=current.data()!;
        final active=Map<String,dynamic>.from(lock.data()?['activeTaskIds'] as Map? ?? {});
        if(!active.values.any((value)=>value==doc.id) || d['fileOpen']!=true) throw StateError(english?'This task file is not open.':'यह काम की फाइल खुली नहीं है।');
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'काम पूरा किया','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'पूरा होने का विवरण दर्ज किया','जुड़ी जानकारी':evidence.text.trim()});
        active.removeWhere((key,value)=>value==doc.id);
        tx.update(doc.reference,{'status':'done','fileOpen':false,'progressPercent':100,'evidence':evidence.text.trim(),'progressNote':evidence.text.trim(),'completedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Completion was saved. The task is retained permanently.':'काम पूरा दर्ज हुआ। यह काम सूची में सुरक्षित रहेगा।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('काम पूरा दर्ज नहीं हुआ: $e')));}
    evidence.dispose();
  }
  Future<void> _block(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final reason=TextEditingController(), tried=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Task blocked — details':'काम अटका है — विवरण'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:reason,minLines:2,maxLines:4,decoration:InputDecoration(labelText:english?'Exact reason':'ठीक कारण',border:const OutlineInputBorder())),
        const SizedBox(height:10),TextField(controller:tried,minLines:2,maxLines:4,decoration:InputDecoration(labelText:english?'What was tried':'क्या-क्या किया',border:const OutlineInputBorder()))])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,reason.text.trim().length>=3),child:Text(english?'Mark blocked':'अटका दर्ज करें'))]));
    if(ok!=true){reason.dispose();tried.dispose();return;}
    try{
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if(!current.exists)throw StateError('काम उपलब्ध नहीं है।');
        final d=current.data()!;
        final active=Map<String,dynamic>.from(lock.data()?['activeTaskIds'] as Map? ?? {});
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'काम अटका दर्ज किया','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':reason.text.trim(),'जुड़ी जानकारी':tried.text.trim()});
        active.removeWhere((key,value)=>value==doc.id);
        tx.update(doc.reference,{'status':'blocked','fileOpen':false,'reason':reason.text.trim(),'lastTriedAt':FieldValue.serverTimestamp(),
          'firstBlockedAt':d['firstBlockedAt']??FieldValue.serverTimestamp(),'attempts':FieldValue.arrayUnion([{'action':'blocked','reason':reason.text.trim(),'tried':tried.text.trim(),'date':DateTime.now().toIso8601String()}]),
          'fileHistory':history,'updatedAt':FieldValue.serverTimestamp()});
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Task marked blocked.':'काम अटका दर्ज हुआ। जिम्मेदारी नहीं बदली गई।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('अटका दर्ज नहीं हुआ: $e')));}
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
        final green=actual.where((d)=>_status(d.data())=='done').length;
        final yellow=running.length;
        final red=actual.where((d)=>_status(d.data())=='blocked').length;
        final waiting=actual.length-green-yellow-red;
        final english=Localizations.localeOf(context).languageCode == 'en';
        final countFor=(String owner)=>actual.where((d)=>(d.data()['owner']??'Admin')==owner).length;
        return ListView(padding:const EdgeInsets.all(12),children:[
          Text(english
            ? 'Master Work List • Total ${actual.length} • Green: $green • Yellow: $yellow • Red: $red • Waiting: $waiting'
            : 'Master Work List • कुल: ${actual.length} • हरे: $green • पीले: $yellow • लाल: $red • प्रतीक्षा: $waiting',
            style:const TextStyle(fontWeight:FontWeight.w900)),
          const SizedBox(height:6),
          Text(english
            ? 'Gemini: ${countFor('Gemini')} • Razia: ${countFor('रजिया')} • Admin: ${countFor('Admin')}'
            : 'जेमिनी: ${countFor('Gemini')} • रजिया: ${countFor('रजिया')} • एडमिन: ${countFor('Admin')}',
            style:const TextStyle(fontWeight:FontWeight.w700)),
          if(running.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(english ? 'Only “${_titleFor(running.first.data(),true)}” is running.' : 'अभी केवल “${_titleFor(running.first.data(),false)}” काम चल रहा है।',style:const TextStyle(fontWeight:FontWeight.w800))),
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
      if((d['progressPercent'] as num?)?.toInt()!=null && ((d['progressPercent'] as num?)?.toInt()??0)>0)
        Text('प्रगति: ${(d['progressPercent'] as num).toInt()}% • ${(d['progressNote']??'').toString()}'),
      if((d['fileHistory'] as List? ?? []).isNotEmpty)
        ExpansionTile(tilePadding:EdgeInsets.zero,title:Text(english?'File history':'फाइल का पूरा इतिहास'),children:[
          for(final entry in (d['fileHistory'] as List? ?? []).whereType<Map>())
            ListTile(dense:true,title:Text((entry['action']??'बदलाव').toString()),
              subtitle:Text('${entry['reason']??''} ${entry['जुड़ी जानकारी']??''}'),
              trailing:Text((entry['at'] is Timestamp ? (entry['at'] as Timestamp).toDate().toLocal().toString().substring(0,16) : (entry['at']??'').toString()),style:const TextStyle(fontSize:10))),
        ]),
      Wrap(spacing:8,children:[
        if(status=='pending'||status=='blocked'||status=='partial'||status=='done')OutlinedButton(onPressed:()=>_start(context,doc),child:Text(status=='done'?(english?'Reopen same file':'वही फाइल फिर खोलें'):(english?'Open file':'फाइल खोलें'))),
        if(status=='running')FilledButton(onPressed:()=>_finish(context,doc),child:Text(english?'Mark complete':'हरा टिक लगाएँ')),
        if(status=='running')TextButton(onPressed:()=>_closePartial(context,doc),child:Text(english?'Close and keep partial':'अधूरा रखकर बंद करें')),
        if(status=='running'||status=='blocked')TextButton(onPressed:()=>_block(context,doc),child:Text(english?'Mark blocked':'अटका दर्ज करें')),
      ]),
    ])));
  }
}
).hasMatch(taskBranch) ||
            safeInstruction.isEmpty || safeInstruction.length > 2000 ||
            RegExp(r'customer|admin profile|manual.?setting|registry record|email|phone|date of birth|\bpin\b|payment|secret|token', caseSensitive: false).hasMatch(safeInstruction)) {
          throw StateError('Task Branch या सुरक्षित निर्देश अमान्य है। निजी जानकारी हटाकर सही सीमा सेव करें।');
        }
        await task.update({
          'branch': taskBranch,
          'agentSafeInstruction': safeInstruction,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final scopeCheck = await task.get();
        if (scopeCheck.data()?['branch'] != taskBranch ||
            scopeCheck.data()?['agentSafeInstruction'] != safeInstruction) {
          throw StateError('Sandbox की सुरक्षित सीमा Firestore से दोबारा पढ़कर सत्यापित नहीं हुई।');
        }
      }

      final sameOwner=await db.collection('adminWorkRegistry').where('owner',isEqualTo:owner).where('status',isEqualTo:'running').limit(5).get();
      if(sameOwner.docs.any((item)=>item.id!=doc.id)) throw StateError(english?'This employee already has an open task.':'इस कर्मचारी का एक काम पहले से खुला है।');
      final latestCheckpoint=await task.collection('checkpoints').orderBy('sequence',descending:true).limit(1).get();
      await db.runTransaction((tx) async {
        final lock=await tx.get(control), current=await tx.get(task);
        if(!current.exists) throw StateError(english?'This task is no longer available.':'यह काम अब उपलब्ध नहीं है।');
        final d=current.data()!, assigned=(d['owner']??'Admin').toString();
        final lockData=lock.data()??{};
        final active=Map<String,dynamic>.from(lockData['activeTaskIds'] as Map? ?? {});
        final legacyActive=(lockData['activeTaskId']??'').toString();
        if(active.isEmpty && legacyActive.isNotEmpty) active['Admin']=legacyActive;
        if(active.isNotEmpty && !active.values.any((value)=>value==doc.id)) {
          throw StateError(english?'Another task is already active. Finish or checkpoint it before starting this task.':'दूसरा काम पहले से सक्रिय है। नया काम शुरू करने से पहले उसे पूरा या Checkpoint करके रोकें।');
        }
        if(d['permissionRequired']==true) {
          final approvals=await db.collection('adminAiPermissions').where('taskId',isEqualTo:doc.id).limit(20).get();
          if(!approvals.docs.any((item)=>item.data()['approved']==true)) throw StateError(english?'Approval is required before this task can start.':'यह काम शुरू करने से पहले अनुमति मंजूर होना जरूरी है।');
        }
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'फाइल खोली','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'काम शुरू या दोबारा शुरू किया'});
        active
          ..clear()
          ..[assigned]=doc.id;
        final resumed=latestCheckpoint.docs.isNotEmpty;
        if(resumed) {
          final checkpoint=latestCheckpoint.docs.first.data();
          history.add({'action':'Checkpoint से दोबारा शुरू','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'पिछला सुरक्षित Checkpoint पढ़ा गया','checkpointId':latestCheckpoint.docs.first.id,'nextStep':checkpoint['nextStep']??''});
        }
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
        tx.update(task,{'status':'running','fileOpen':true,'evidence':FieldValue.delete(),'completedAt':FieldValue.delete(),'startedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history,'sandboxPendingBuild':FieldValue.delete(),
          if(resumed) 'progressNote':latestCheckpoint.docs.first.data()['nextStep']??d['progressNote']??''});
      });
      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'The same task file has been opened.':'काम की वही फाइल खोल दी गई है।')));
    } catch(e) { if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Could not open the task file: $e':'काम की फाइल नहीं खुली: $e'))); }
  }
  Future<void> _closePartial(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final note=TextEditingController(text:(doc.data()['progressNote']??'').toString());
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Close file and keep progress':'फाइल बंद करें, अधूरा काम सुरक्षित रखें'),
      content:TextField(controller:note,minLines:2,maxLines:5,decoration:InputDecoration(labelText:english?'What was added / remaining':'क्या जुड़ा और क्या बाकी है',border:const OutlineInputBorder())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(english?'Close file':'फाइल बंद करें'))]));
    if(accepted!=true){note.dispose();return;}
    try{
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if(!current.exists)throw StateError('काम उपलब्ध नहीं है।');
        final d=current.data()!, owner=(d['owner']??'Admin').toString();
        final active=Map<String,dynamic>.from(lock.data()?['activeTaskIds'] as Map? ?? {});
        if(!active.values.any((value)=>value==doc.id))throw StateError('यह Task वैश्विक लॉक में सक्रिय नहीं है।');
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'फाइल बंद की','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'अभी के लिए काम रोका','जुड़ी जानकारी':note.text.trim()});
        active.removeWhere((key,value)=>value==doc.id);
        final sequence=history.length;
        final checkpointRef=doc.reference.collection('checkpoints').doc('cp-${sequence.toString().padLeft(6,'0')}');
        tx.set(checkpointRef,{'taskId':doc.id,'sequence':sequence,'summary':note.text.trim(),'nextStep':note.text.trim(),
          'filesChanged':List<String>.from(d['sourcePaths'] as List? ?? []),'testsPassed':<String>[],'testsFailed':<String>[],
          'buildNumber':'unknown','buildStatus':'not-run','lastError':'','currentAgent':owner,'nextAgent':'pending-availability',
          'createdAt':FieldValue.serverTimestamp()});
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
        final progress=(d['progressPercent'] as num?)?.toInt()??0;
        tx.update(doc.reference,{'fileOpen':false,'status':progress>0?'partial':'pending','progressNote':note.text.trim(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'File closed; progress was kept.':'फाइल बंद हुई; अधूरा काम सुरक्षित है।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('फाइल बंद नहीं हुई: $e')));}
    note.dispose();
  }
  Future<void> _finish(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final evidence=TextEditingController();
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Proof of completion':'पूरा होने का विवरण'),
      content:TextField(controller:evidence,minLines:3,maxLines:6,decoration:InputDecoration(labelText:english?'What was completed':'क्या-क्या पूरा हुआ',border:const OutlineInputBorder())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,evidence.text.trim().length>=3),child:Text(english?'Submit':'पूरा दर्ज करें'))]));
    if(accepted!=true){evidence.dispose();return;}
    try {
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if(!current.exists)throw StateError('काम उपलब्ध नहीं है।');
        final d=current.data()!;
        final active=Map<String,dynamic>.from(lock.data()?['activeTaskIds'] as Map? ?? {});
        if(!active.values.any((value)=>value==doc.id) || d['fileOpen']!=true) throw StateError(english?'This task file is not open.':'यह काम की फाइल खुली नहीं है।');
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'काम पूरा किया','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':'पूरा होने का विवरण दर्ज किया','जुड़ी जानकारी':evidence.text.trim()});
        active.removeWhere((key,value)=>value==doc.id);
        tx.update(doc.reference,{'status':'done','fileOpen':false,'progressPercent':100,'evidence':evidence.text.trim(),'progressNote':evidence.text.trim(),'completedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Completion was saved. The task is retained permanently.':'काम पूरा दर्ज हुआ। यह काम सूची में सुरक्षित रहेगा।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('काम पूरा दर्ज नहीं हुआ: $e')));}
    evidence.dispose();
  }
  Future<void> _block(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc) async {
    final english=Localizations.localeOf(context).languageCode == 'en';
    final reason=TextEditingController(), tried=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(english?'Task blocked — details':'काम अटका है — विवरण'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:reason,minLines:2,maxLines:4,decoration:InputDecoration(labelText:english?'Exact reason':'ठीक कारण',border:const OutlineInputBorder())),
        const SizedBox(height:10),TextField(controller:tried,minLines:2,maxLines:4,decoration:InputDecoration(labelText:english?'What was tried':'क्या-क्या किया',border:const OutlineInputBorder()))])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(english?'Cancel':'रद्द')),FilledButton(onPressed:()=>Navigator.pop(ctx,reason.text.trim().length>=3),child:Text(english?'Mark blocked':'अटका दर्ज करें'))]));
    if(ok!=true){reason.dispose();tried.dispose();return;}
    try{
      final db=FirebaseFirestore.instance, control=db.collection('adminWorkRegistryControl').doc('current');
      await db.runTransaction((tx)async{
        final lock=await tx.get(control), current=await tx.get(doc.reference);
        if(!current.exists)throw StateError('काम उपलब्ध नहीं है।');
        final d=current.data()!;
        final active=Map<String,dynamic>.from(lock.data()?['activeTaskIds'] as Map? ?? {});
        final history=List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)));
        history.add({'action':'काम अटका दर्ज किया','at':Timestamp.now(),'by':FirebaseAuth.instance.currentUser?.uid??'Admin','reason':reason.text.trim(),'जुड़ी जानकारी':tried.text.trim()});
        active.removeWhere((key,value)=>value==doc.id);
        tx.update(doc.reference,{'status':'blocked','fileOpen':false,'reason':reason.text.trim(),'lastTriedAt':FieldValue.serverTimestamp(),
          'firstBlockedAt':d['firstBlockedAt']??FieldValue.serverTimestamp(),'attempts':FieldValue.arrayUnion([{'action':'blocked','reason':reason.text.trim(),'tried':tried.text.trim(),'date':DateTime.now().toIso8601String()}]),
          'fileHistory':history,'updatedAt':FieldValue.serverTimestamp()});
        tx.set(control,{'activeTaskIds':active,'activeTaskId':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
      });
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(english?'Task marked blocked.':'काम अटका दर्ज हुआ। जिम्मेदारी नहीं बदली गई।')));
    }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('अटका दर्ज नहीं हुआ: $e')));}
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
        final green=actual.where((d)=>_status(d.data())=='done').length;
        final yellow=running.length;
        final red=actual.where((d)=>_status(d.data())=='blocked').length;
        final waiting=actual.length-green-yellow-red;
        final english=Localizations.localeOf(context).languageCode == 'en';
        final countFor=(String owner)=>actual.where((d)=>(d.data()['owner']??'Admin')==owner).length;
        return ListView(padding:const EdgeInsets.all(12),children:[
          Text(english
            ? 'Master Work List • Total ${actual.length} • Green: $green • Yellow: $yellow • Red: $red • Waiting: $waiting'
            : 'Master Work List • कुल: ${actual.length} • हरे: $green • पीले: $yellow • लाल: $red • प्रतीक्षा: $waiting',
            style:const TextStyle(fontWeight:FontWeight.w900)),
          const SizedBox(height:6),
          Text(english
            ? 'Gemini: ${countFor('Gemini')} • Razia: ${countFor('रजिया')} • Admin: ${countFor('Admin')}'
            : 'जेमिनी: ${countFor('Gemini')} • रजिया: ${countFor('रजिया')} • एडमिन: ${countFor('Admin')}',
            style:const TextStyle(fontWeight:FontWeight.w700)),
          if(running.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(english ? 'Only “${_titleFor(running.first.data(),true)}” is running.' : 'अभी केवल “${_titleFor(running.first.data(),false)}” काम चल रहा है।',style:const TextStyle(fontWeight:FontWeight.w800))),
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
      if((d['progressPercent'] as num?)?.toInt()!=null && ((d['progressPercent'] as num?)?.toInt()??0)>0)
        Text('प्रगति: ${(d['progressPercent'] as num).toInt()}% • ${(d['progressNote']??'').toString()}'),
      if((d['fileHistory'] as List? ?? []).isNotEmpty)
        ExpansionTile(tilePadding:EdgeInsets.zero,title:Text(english?'File history':'फाइल का पूरा इतिहास'),children:[
          for(final entry in (d['fileHistory'] as List? ?? []).whereType<Map>())
            ListTile(dense:true,title:Text((entry['action']??'बदलाव').toString()),
              subtitle:Text('${entry['reason']??''} ${entry['जुड़ी जानकारी']??''}'),
              trailing:Text((entry['at'] is Timestamp ? (entry['at'] as Timestamp).toDate().toLocal().toString().substring(0,16) : (entry['at']??'').toString()),style:const TextStyle(fontSize:10))),
        ]),
      Wrap(spacing:8,children:[
        if(status=='pending'||status=='blocked'||status=='partial'||status=='done')OutlinedButton(onPressed:()=>_start(context,doc),child:Text(status=='done'?(english?'Reopen same file':'वही फाइल फिर खोलें'):(english?'Open file':'फाइल खोलें'))),
        if(status=='running')FilledButton(onPressed:()=>_finish(context,doc),child:Text(english?'Mark complete':'हरा टिक लगाएँ')),
        if(status=='running')TextButton(onPressed:()=>_closePartial(context,doc),child:Text(english?'Close and keep partial':'अधूरा रखकर बंद करें')),
        if(status=='running'||status=='blocked')TextButton(onPressed:()=>_block(context,doc),child:Text(english?'Mark blocked':'अटका दर्ज करें')),
      ]),
    ])));
  }
}
