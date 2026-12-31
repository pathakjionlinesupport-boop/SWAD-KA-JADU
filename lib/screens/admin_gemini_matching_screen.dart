import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'package:flutter/services.dart';
import '../services/gemini_matching_service.dart';
import '../services/trash_action_coordinator.dart';
import '../services/intelligent_diary_service.dart';
import '../theme/app_theme.dart';

class AdminGeminiMatchingScreen extends StatefulWidget {
  const AdminGeminiMatchingScreen({super.key, this.embedded = false});
  final bool embedded;
  @override State<AdminGeminiMatchingScreen> createState()=>_AdminGeminiMatchingScreenState();
}
class _AdminGeminiMatchingScreenState extends State<AdminGeminiMatchingScreen>{
  bool _running=false;
  final _service=GeminiMatchingService.instance;
  Future<void> _run() async {
    setState(()=>_running=true);
    try {
      final n=await _service.runBatch(force:true);
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(n==0?'अभी कोई नया उपयुक्त मिलान नहीं मिला।':'$n नए Gemini प्रस्ताव Draft Manager में आए।')));
    } catch(e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('मिलान प्रक्रिया पूरी नहीं हुई: $e')));
    } finally {if(mounted)setState(()=>_running=false);}
  }
  Future<void> _manualCreate() async {
    try {
      final db = FirebaseFirestore.instance;
      final requests = (await db.collection('specialServiceBookings')
          .where('bookingStatus', isEqualTo: 'pending').limit(100).get()).docs;
      final workers = (await db.collection('serviceWorkers')
          .where('status', isEqualTo: 'approved').limit(150).get()).docs;
      final profiles = (await db.collection('marriageProfiles')
          .where('status', isEqualTo: 'approved').limit(150).get()).docs;
      String type = 'service';
      String? sourceId = requests.isEmpty ? null : requests.first.id;
      String? candidateId;
      final selection = await showDialog<Map<String, String>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialog) {
          final sourceOptions = type == 'service'
              ? requests
              : profiles.where((p) => p.data()['profileType'] == 'वधू').toList();
          final sourceMatches = sourceOptions.where((d) => d.id == sourceId).toList();
          final source = sourceMatches.isEmpty ? null : sourceMatches.first;
          final candidateOptions = type == 'service'
              ? workers.where((w) => source != null &&
                  w.data()['category'] == (source.data()['serviceCategory'] ?? source.data()['workType']) &&
                  w.data()['uid'] != source.data()['uid']).toList()
              : profiles.where((p) => source != null &&
                  p.data()['profileType'] == 'वर' &&
                  p.data()['uid'] != source.data()['uid']).toList();
          final validCandidate = candidateOptions.any((d) => d.id == candidateId)
              ? candidateId
              : (candidateOptions.isEmpty ? null : candidateOptions.first.id);
          return AlertDialog(
            title: const Text('Admin हाथ से मिलान चुनें'),
            content: SizedBox(width: double.maxFinite, child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'मिलान का प्रकार'),
                  items: const [
                    DropdownMenuItem(value: 'service', child: Text('घर / दुकान / पंडित सेवा')),
                    DropdownMenuItem(value: 'marriage', child: Text('विवाह परिचय')),
                  ],
                  onChanged: (value) => setDialog(() {
                    type = value ?? 'service';
                    final nextSources = type == 'service'
                        ? requests
                        : profiles.where((p) => p.data()['profileType'] == 'वधू').toList();
                    sourceId = nextSources.isEmpty ? null : nextSources.first.id;
                    candidateId = null;
                  }),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: source == null ? null : source.id,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: type == 'service' ? 'लंबित सेवा बुकिंग' : 'वधू प्रोफाइल'),
                  items: sourceOptions.map((d) => DropdownMenuItem<String>(
                    value: d.id,
                    child: Text((d.data()['customerName'] ?? d.data()['name'] ?? d.id).toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (value) => setDialog(() { sourceId = value; candidateId = null; }),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: validCandidate,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: type == 'service' ? 'मंजूर कारीगर' : 'वर प्रोफाइल'),
                  items: candidateOptions.map((d) => DropdownMenuItem<String>(
                    value: d.id,
                    child: Text((d.data()['customerName'] ?? d.data()['name'] ?? d.id).toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (value) => setDialog(() => candidateId = value),
                ),
                if (sourceOptions.isEmpty || candidateOptions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('इस प्रकार के लिए उपयुक्त लंबित अनुरोध या मंजूर उम्मीदवार उपलब्ध नहीं है।'),
                  ),
              ],
            )),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द')),
              FilledButton(
                onPressed: source == null || validCandidate == null ? null : () =>
                    Navigator.pop(dialogContext, {'type': type, 'sourceId': source.id, 'candidateId': validCandidate}),
                child: const Text('Manual Draft बनाएँ'),
              ),
            ],
          );
        }),
      );
      if (selection == null) return;
      await db.collection('matchingDrafts').add({
        'serviceType': selection['type'],
        'sourceAId': selection['sourceId'],
        'sourceBId': selection['candidateId'],
        'candidateId': selection['candidateId'],
        'reason': 'Admin ने उम्मीदवार को हाथ से चुना है। अंतिम निर्णय से पहले दोनों पक्षों की जानकारी और सहमति जाँचें।',
        'matchedCriteria': <String>[],
        'gaps': <String>['हाथ से चुना गया प्रस्ताव; Admin द्वारा तथ्य और सहमति सत्यापित करें।'],
        'confidence': 'manual',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await IntelligentDiaryService.instance.record(
        action: 'Manual matching proposal created',
        how: 'Manual Setting / Smart Draft Box → Admin selected source and candidate → matchingDrafts',
        why: 'Admin ने खुद उम्मीदवार चुना; अंतिम Match से पहले दोनों पक्षों की सहमति जरूरी',
        result: 'Manual matching Draft सेव हुआ।', status: 'success',
        safeDetails: {'serviceType': selection['type'] ?? ''});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Manual matching Draft बन गया। दोनों पक्षों की सहमति के बाद ही Accept करें。')),
      );
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Manual matching proposal creation failed', how: 'Admin selected source and candidate',
        why: 'Manual matching Draft बनाना', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Manual matching Draft नहीं बना: $error')),
      );
    }
  }

  Future<void> _open(String id,Map<String,dynamic> d) async {
    try {
      final p=await _service.loadParties(d);
      if(!mounted)return;
      final a=p['a'] as Map<String,dynamic>, b=p['b'] as Map<String,dynamic>;
      bool consentA=false,consentB=false,busy=false;
      await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
        title:Text(d['serviceType']=='marriage'?'विवाह मिलान • एडमिन समीक्षा':'सेवा मिलान • एडमिन समीक्षा'),
        content:SizedBox(width:double.maxFinite,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(d['confidence'] == 'manual' ? 'Admin द्वारा हाथ से चुना गया प्रस्ताव' : 'Gemini का सुझाव',style:Theme.of(ctx).textTheme.titleMedium),
          Text((d['reason']??'').toString()),
          const SizedBox(height:4),
          Text(d['confidence'] == 'manual'
              ? 'चयन प्रकार: Admin manual'
              : 'Gemini confidence: ${(d['confidence']??'अज्ञात').toString()}',
              style:const TextStyle(fontWeight:FontWeight.w700)),
          const SizedBox(height:8),
          Text('मेल के बिंदु: ${(d['matchedCriteria'] as List? ?? []).join(' • ')}'),
          if((d['gaps'] as List? ?? []).isNotEmpty) Text('ध्यान देने योग्य: ${(d['gaps'] as List).join(' • ')}'),
          const Divider(height:24),
          _party('पहला पक्ष',a,d['serviceType']=='marriage'),
          const Divider(height:24),
          _party('दूसरा पक्ष',b,d['serviceType']=='marriage'),
          const Divider(height:24),
          CheckboxListTile(value:consentA,onChanged:(v)=>setDialog(()=>consentA=v??false),contentPadding:EdgeInsets.zero,title:const Text('पहले पक्ष से बात हुई और संपर्क साझा करने की अनुमति मिली')),
          CheckboxListTile(value:consentB,onChanged:(v)=>setDialog(()=>consentB=v??false),contentPadding:EdgeInsets.zero,title:const Text('दूसरे पक्ष से बात हुई और संपर्क साझा करने की अनुमति मिली')),
          const Text('दोनों की स्पष्ट सहमति के बिना Accept न करें। Accept के बाद ही संपर्क विवरण दोनों पक्षों को उपलब्ध होंगे।',style:TextStyle(fontSize:12)),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('वापस')),
          TextButton(onPressed:busy?null:()async{setDialog(()=>busy=true);try{final moved = await TrashActionCoordinator.move(context: context, collection: 'matchingDrafts', id: id, displayName: 'Matching proposal $id');if(moved && ctx.mounted)Navigator.pop(ctx);}catch(e){setDialog(()=>busy=false);if(ctx.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}},child:const Text('Reject')),
          OutlinedButton(onPressed:busy?null:()async{setDialog(()=>busy=true);try{final moved = await TrashActionCoordinator.move(context: context, collection: 'matchingDrafts', id: id, displayName: 'Matching proposal $id');if(moved){await _service.runBatch(force:true, excludeSourceId: d['sourceAId']?.toString(), excludeCandidateId: d['sourceBId']?.toString());if(ctx.mounted)Navigator.pop(ctx);}}catch(e){setDialog(()=>busy=false);if(ctx.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}},child:const Text('Another')),
          FilledButton(onPressed:busy||!consentA||!consentB?null:()async{setDialog(()=>busy=true);try{await _service.accept(id,d,p);if(ctx.mounted)Navigator.pop(ctx);if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('डील पक्की हुई। दोनों पक्षों के लिए संपर्क विवरण उपलब्ध करा दिए गए।')));}catch(e){setDialog(()=>busy=false);if(ctx.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('स्वीकृति नहीं हुई: $e')));}},child:Text(busy?'प्रतीक्षा…':'Accept • डील पक्की')),
        ],
      )));
    } catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('पक्षों की जानकारी नहीं खुली: $e')));}
  }
  Widget _party(String title,Map<String,dynamic> d,bool marriage){
    final name=d['name']??d['customerName']??'नाम उपलब्ध नहीं';
    final phone=d['phone']??d['customerPhone']??'नंबर उपलब्ध नहीं';
    final email=d['email']??d['customerEmail']??'';
    final lines=marriage?[
      'प्रोफाइल: ${d['profileType']??''}','आयु: ${d['age']??''}',
      'शिक्षा: ${d['education']??''}','पेशा: ${d['profession']??''}',
      'शहर: ${d['city']??''}','परिचय: ${d['about']??''}',
    ]:[
      'काम / कैटेगरी: ${d['workType']??d['serviceCategory']??d['category']??''}',
      'विवरण / हुनर: ${d['description']??d['skills']??''}',
      'क्षेत्र: ${d['serviceAddress']??d['serviceArea']??''}',
      'अनुभव: ${d['experienceYears']??'—'}',
      'दर: ${d['expectedRate']??'बातचीत से'}',
    ];
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),
      Text('नाम: $name'),Text('मोबाइल: $phone'),
      if(email.toString().isNotEmpty)Text('ईमेल: $email'),
      ...lines.map((v)=>Text(v)),
      Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:() { Clipboard.setData(ClipboardData(text:phone.toString())); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('मोबाइल नंबर कॉपी हो गया।'))); },icon:const Icon(Icons.copy),label:const Text('नंबर कॉपी करें'))),
    ]);
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar: widget.embedded ? null : AppBar(title:Row(children:[BrandEmblem(size:30),const SizedBox(width:9),const Expanded(child:Text('DRAFT BOX • मिलान समीक्षा',maxLines:1,overflow:TextOverflow.ellipsis))])),
    body:Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('विवाह और सेवा मिलान प्रस्ताव',style:TextStyle(fontWeight:FontWeight.w900,fontSize:18)),
        const Text('Gemini उपयुक्त जोड़ी खोजकर प्रस्ताव बनाएगा। एडमिन दोनों से अलग-अलग बात करेगा। केवल दोनों की सहमति के बाद Accept करें।'),
        const SizedBox(height:10),
        SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:_running?null:_run,icon:_running?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.auto_awesome),label:Text(_running?'Gemini मिलान कर रहा है…':'Gemini से सभी नए मिलान खोजें'))),
        const SizedBox(height: 8),
        SizedBox(width:double.infinity,child:OutlinedButton.icon(
          onPressed: _running ? null : _manualCreate,
          icon: const Icon(Icons.touch_app_rounded),
          label: const Text('Admin हाथ से मिलान चुनें'),
        )),
      ])))),
      Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream:FirebaseFirestore.instance.collection('matchingDrafts').where('status',isEqualTo:'pending').snapshots(),
        builder:(context,snap){
          if(snap.hasError)return const Center(child:Text('ड्राफ्ट लोड नहीं हुए। Firestore index / rules जाँचें।'));
          if(!snap.hasData)return const Center(child:CircularProgressIndicator());
          if(snap.data!.docs.isEmpty)return const Center(child:Text('अभी कोई लंबित मिलान नहीं। Gemini से मिलान खोजें।'));
          return ListView.builder(itemCount:snap.data!.docs.length,itemBuilder:(context,i){
            final doc=snap.data!.docs[i],d=doc.data();
            return Card(margin:const EdgeInsets.symmetric(horizontal:12,vertical:6),child:ListTile(
              leading:Icon(d['serviceType']=='marriage'?Icons.favorite:Icons.handshake,color:AppTheme.emerald),
              title:Text(d['serviceType']=='marriage'?'विवाह परिचय मिलान':'काम / सर्विस मिलान'),
              subtitle:Text((d['reason']??'').toString(),maxLines:3,overflow:TextOverflow.ellipsis),
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>_open(doc.id,d),
            ));
          });
        },
      )),
    ]),
  );
}
