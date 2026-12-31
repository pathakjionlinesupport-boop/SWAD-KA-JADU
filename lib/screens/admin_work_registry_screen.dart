import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';

class AdminWorkRegistryScreen extends StatelessWidget {
  const AdminWorkRegistryScreen({super.key});

  String _status(Map<String,dynamic> data) {
    final raw = (data['status'] ?? 'pending').toString();
    if (raw == 'done' && (data['evidence'] is! String || (data['evidence'] as String).trim().isEmpty)) return 'pending';
    return raw;
  }
  String _label(String value) => switch(value) {
    'running' => 'चल रहा है', 'done' => 'हो गया', 'blocked' => 'अटका है', _ => 'Pending'
  };
  int _blockedDays(Map<String,dynamic> data) {
    final value = data['firstBlockedAt'];
    if (value is! Timestamp) return 0;
    return DateTime.now().difference(value.toDate()).inDays;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children:[BrandEmblem(size:28),const SizedBox(width:8),const Expanded(child:Text('कार्य सूची'))])),
    body: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream: FirebaseFirestore.instance.collection('adminWorkRegistry').orderBy('updatedAt',descending:true).snapshots(),
      builder:(context,snapshot) {
        if(snapshot.hasError) return Center(child:Padding(padding:const EdgeInsets.all(20),child:Text('कार्य सूची नहीं पढ़ी जा सकी। कारण: ${snapshot.error}')));
        if(!snapshot.hasData) return const Center(child:CircularProgressIndicator());
        final docs=snapshot.data!.docs;
        if(docs.isEmpty) return const Center(child:Padding(padding:EdgeInsets.all(24),child:Text('अभी Repository Audit ने कोई वास्तविक कार्य सूची प्रकाशित नहीं की है। खाली सूची को पूरा ऐप नहीं माना जाएगा।')));
        return ListView(padding:const EdgeInsets.all(12),children:[
          Text('कुल ${docs.length} दर्ज कार्य • स्थिति Firestore से live पढ़ी जा रही है।',style:const TextStyle(fontWeight:FontWeight.w800)),
          const SizedBox(height:8),
          for(final doc in docs) Builder(builder:(context) {
            final d=doc.data(); final status=_status(d); final evidence=(d['evidence']??'').toString();
            final reason=(d['reason']??'').toString();
            return Card(child:ListTile(
              leading:Icon(status=='done'?Icons.verified:status=='blocked'?Icons.warning_amber_rounded:status=='running'?Icons.sync:Icons.pending_actions),
              title:Text((d['title']??doc.id).toString(),style:const TextStyle(fontWeight:FontWeight.w800)),
              subtitle:Text('जिम्मेदार: ${d['owner']??'Admin'} • ${_label(status)}'
                '${reason.isEmpty?'':'\\nकारण: $reason'}'
                '${status=='blocked'?'\\nअटका: ${_blockedDays(d)} दिन':''}'
                '${evidence.isEmpty?'':'\\nसबूत: $evidence'}'),
            ));
          }),
        ]);
      },
    ),
  );
}
