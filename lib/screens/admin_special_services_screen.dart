import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AdminSpecialServicesScreen extends StatefulWidget {
  const AdminSpecialServicesScreen({super.key});
  @override State<AdminSpecialServicesScreen> createState() => _AdminSpecialServicesScreenState();
}
class _AdminSpecialServicesScreenState extends State<AdminSpecialServicesScreen> {
  int _tab = 0;
  @override void dispose() { super.dispose(); }
  Future<void> _assignWorker(String bookingId, Map<String, dynamic> booking) async {
    final requestedCategory = (booking['workType'] ?? booking['serviceCategory'] ?? '').toString().trim();
    final snap = await FirebaseFirestore.instance.collection('serviceWorkers').where('status', isEqualTo: 'approved').get();
    if (!mounted) return;
    final matching = snap.docs.where((doc) {
      final worker = doc.data();
      return (worker['category'] ?? '').toString().trim() == requestedCategory;
    }).toList();
    if (matching.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(requestedCategory.isEmpty
          ? 'इस बुकिंग की कैटेगरी उपलब्ध नहीं है।'
          : '“$requestedCategory” कैटेगरी का कोई स्वीकृत कारीगर अभी उपलब्ध नहीं है। पहले उसी कैटेगरी का कारीगर मंजूर करें।'),
      ));
      return;
    }
    String? selected = matching.first.id;
    final chosen = await showDialog<String>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: Text('काम के अनुसार कारीगर • $requestedCategory'),
      content: DropdownButtonFormField<String>(value: selected, isExpanded: true,
        items: matching.map((d) => DropdownMenuItem(value: d.id, child: Text('${d.data()['customerName'] ?? ''} • ${d.data()['serviceArea'] ?? ''}', overflow: TextOverflow.ellipsis))).toList(),
        onChanged: (v) => setDialog(() => selected = v)),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')), FilledButton(onPressed: () => Navigator.pop(ctx, selected), child: const Text('असाइन करें'))],
    )));
    if (chosen == null) return;
    final worker = matching.firstWhere((d) => d.id == chosen).data();
    await _update('specialServiceBookings', bookingId, {
      'assignedWorkerId': chosen, 'assignedWorkerName': worker['customerName'] ?? '',
      'assignedWorkerPhone': worker['phone'] ?? '', 'workerUid': worker['uid'] ?? '',
    });
  }
  Future<void> _recordCompletion(String bookingId, Map<String,dynamic> data) async {
    final amount = TextEditingController(text: ((data['jobAmount'] as num?)?.toDouble() ?? 0).toString());
    bool customer = data['customerConfirmed'] == true, worker = data['workerConfirmed'] == true;
    final saved = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: const Text('काम पूरा होने की पुष्टि'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'दोनों पक्षों द्वारा तय कुल मजदूरी / सेवा राशि (₹)')),
        CheckboxListTile(value: customer, onChanged: (v) => setDialog(() => customer = v ?? false), contentPadding: EdgeInsets.zero, title: const Text('ग्राहक ने काम पूरा होने की पुष्टि की')),
        CheckboxListTile(value: worker, onChanged: (v) => setDialog(() => worker = v ?? false), contentPadding: EdgeInsets.zero, title: const Text('कारीगर ने काम पूरा होने की पुष्टि की')),
        const Text('दोनों पक्षों की पुष्टि के बाद ही दोनों तरफ का प्लेटफॉर्म शुल्क देय होगा। पुष्टि फोन पर लेकर एडमिन दर्ज करे।', style: TextStyle(fontSize: 12)),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('रद्द')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('सेव करें'))],
    )));
    if (saved != true) { amount.dispose(); return; }
    final job = double.tryParse(amount.text.trim()); amount.dispose();
    if (job == null || job < 0) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सही राशि दर्ज करें।'))); return; }
    final cp = (data['customerFeePercent'] as num?)?.toDouble() ?? 0;
    final wp = (data['workerFeePercent'] as num?)?.toDouble() ?? 0;
    final both = customer && worker && job > 0;
    await _update('specialServiceBookings', bookingId, {
      'jobAmount': job, 'customerConfirmed': customer, 'workerConfirmed': worker,
      'bookingStatus': both ? 'completed' : 'confirmed',
      'feeStatus': both ? (cp + wp > 0 ? 'due' : 'waived') : 'not_due',
      'customerFeeAmount': both ? double.parse((job * cp / 100).toStringAsFixed(2)) : 0,
      'workerFeeAmount': both ? double.parse((job * wp / 100).toStringAsFixed(2)) : 0,
    });
  }
  Future<void> _update(String collection, String id, Map<String, dynamic> changes) async {
    try {
      await FirebaseFirestore.instance.collection(collection).doc(id).update({
        ...changes, 'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('रिकॉर्ड अपडेट हो गया।')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('अपडेट नहीं हुआ। अनुमति और इंटरनेट जाँचें।')));
    }
  }
  String _date(dynamic value) => value is Timestamp ? '${value.toDate().day}/${value.toDate().month}/${value.toDate().year}' : '—';
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('विशेष सेवाएँ • एडमिन नियंत्रण')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(10), child: SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 0, label: Text('बुकिंग'), icon: Icon(Icons.work_outline)),
          ButtonSegment(value: 1, label: Text('कारीगर'), icon: Icon(Icons.construction)),
          ButtonSegment(value: 2, label: Text('विवाह'), icon: Icon(Icons.favorite_outline)),
          ButtonSegment(value: 3, label: Text('शुल्क'), icon: Icon(Icons.percent_rounded)),
        ],
        selected: {_tab}, onSelectionChanged: (s) => setState(() => _tab = s.first),
      )),
      Expanded(child: _tab == 0 ? _bookings() : _tab == 1 ? _workers() : _tab == 2 ? _marriage() : _settings()),
    ]),
  );
  Widget _bookings() => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream: FirebaseFirestore.instance.collection('specialServiceBookings').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return const Center(child: Text('बुकिंग लोड नहीं हुई। Firestore नियम जाँचें।'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Center(child: Text('अभी कोई विशेष बुकिंग नहीं।'));
      return ListView.builder(padding: const EdgeInsets.all(12), itemCount: snap.data!.docs.length, itemBuilder: (context, i) {
        final doc = snap.data!.docs[i], d = doc.data(), status = (d['bookingStatus'] ?? 'pending').toString();
        return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${d['serviceCategory'] ?? ''} • ${d['workType'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          Text('ग्राहक: ${d['customerName'] ?? ''} • ${d['customerPhone'] ?? ''}'),
          Text('तारीख: ${_date(d['preferredDate'])}'),
          Text('स्थान: ${d['serviceAddress'] ?? ''}'),
          Text('काम: ${d['description'] ?? ''}'),
          if ((d['assignedWorkerName'] ?? '').toString().isNotEmpty) Text('असाइन कारीगर: ${d['assignedWorkerName']} • ${d['assignedWorkerPhone'] ?? ''}'),
          Text('मजदूरी: ₹${d['jobAmount'] ?? 0} • ग्राहक शुल्क: ₹${d['customerFeeAmount'] ?? 0} • कारीगर शुल्क: ₹${d['workerFeeAmount'] ?? 0} • शुल्क स्थिति: ${d['feeStatus'] ?? 'not_due'}'),
          Text('स्थिति: $status', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.emerald)),
          Wrap(spacing: 6, children: [
            TextButton(onPressed: () => _update('specialServiceBookings', doc.id, {'bookingStatus':'contacted'}), child: const Text('संपर्क किया')),
            TextButton(onPressed: () => _update('specialServiceBookings', doc.id, {'bookingStatus':'confirmed'}), child: const Text('कन्फर्म')),
            TextButton(onPressed: () => _assignWorker(doc.id, d), child: const Text('मिलती कैटेगरी का कारीगर असाइन')),
            TextButton(onPressed: () => _recordCompletion(doc.id, d), child: const Text('दोनों की पुष्टि / शुल्क')),
            if (status == 'completed' && d['feeStatus'] == 'due') TextButton(onPressed: () => _update('specialServiceBookings', doc.id, {'feeStatus':'paid'}), child: const Text('शुल्क प्राप्त')) ,
            TextButton(onPressed: () => _update('specialServiceBookings', doc.id, {'bookingStatus':'rejected'}), child: const Text('रिजेक्ट')),
          ]),
        ])));
      });
    },
  );
  Widget _workers() => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream: FirebaseFirestore.instance.collection('serviceWorkers').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return const Center(child: Text('कारीगर सूची लोड नहीं हुई।'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Center(child: Text('अभी कोई कारीगर पंजीकृत नहीं।'));
      return ListView.builder(padding: const EdgeInsets.all(12), itemCount: snap.data!.docs.length, itemBuilder: (context, i) {
        final doc = snap.data!.docs[i], d = doc.data(), status = (d['status'] ?? 'pending').toString();
        return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${d['category'] ?? ''} • ${d['customerName'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          Text('मोबाइल: ${d['phone'] ?? ''} • क्षेत्र: ${d['serviceArea'] ?? ''}'),
          Text('अनुभव: ${d['experienceYears'] ?? 0} वर्ष • हुनर: ${d['skills'] ?? ''}'),
          Text('फीस: ${d['expectedRate'] ?? 'बातचीत से'} • स्थिति: $status • रिकॉर्ड: ${d['performanceRecord'] ?? 'new'}'),
          Wrap(spacing: 6, children: [
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'status':'approved'}), child: const Text('मंजूर')),
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'status':'rejected'}), child: const Text('अस्वीकृत')),
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'status':'paused'}), child: const Text('रोकें')),
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'performanceRecord':'reliable'}), child: const Text('विश्वसनीय')),
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'performanceRecord':'top_rated'}), child: const Text('बेहतर रिकॉर्ड')),
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'performanceRecord':'warning'}), child: const Text('चेतावनी')),
          ]),
        ])));
      });
    },
  );
  Widget _settings() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gold.withOpacity(.7))),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Classic सदस्यता और सेवा शुल्क', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        SizedBox(height: 10),
        Text('• सक्रिय Classic कार्ड वाले ग्राहक: 0% ग्राहक प्लेटफॉर्म शुल्क।\n• बिना सक्रिय Classic कार्ड वाले ग्राहक: काम पूरा होने पर 20% ग्राहक प्लेटफॉर्म शुल्क।\n• बुकिंग अनुरोध, कारीगर पंजीकरण और विवाह परिचय जमा करना मुफ्त है।\n• कारीगर से अभी कोई प्लेटफॉर्म शुल्क नहीं लिया जाएगा।', style: TextStyle(height: 1.55)),
      ]),
    ),
    const SizedBox(height: 14),
    const Text('शुल्क केवल तभी देय दर्ज होगा जब ग्राहक और कारीगर दोनों काम पूरा होने की पुष्टि करें। एडमिन वास्तविक प्राप्ति बाहर से जाँचकर “शुल्क प्राप्त” दर्ज करे। ऐप अपने आप बैंक से पैसा नहीं काटता और न ही भुगतान/सेटलमेंट करता है।', style: TextStyle(fontSize: 13, height: 1.5)),
    const SizedBox(height: 14),
    const Text('पुरानी बुकिंग में पहले से सुरक्षित शुल्क दर नहीं बदलेगी। नई बुकिंग पर Classic कार्ड की स्थिति जाँचकर दर तय होगी।', style: TextStyle(fontSize: 12, height: 1.45)),
  ]);
  Widget _marriage() => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream: FirebaseFirestore.instance.collection('marriageProfiles').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return const Center(child: Text('विवाह परिचय सूची लोड नहीं हुई।'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Center(child: Text('अभी कोई विवाह परिचय नहीं।'));
      return ListView.builder(padding: const EdgeInsets.all(12), itemCount: snap.data!.docs.length, itemBuilder: (context, i) {
        final doc = snap.data!.docs[i], d = doc.data(), status = (d['status'] ?? 'pending').toString();
        return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${d['profileType'] ?? ''} • ${d['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          Text('आयु: ${d['age'] ?? ''} • शिक्षा: ${d['education'] ?? ''}'),
          Text('पेशा: ${d['profession'] ?? ''} • शहर: ${d['city'] ?? ''}'),
          Text('मोबाइल: ${d['phone'] ?? ''}'),
          if ((d['about'] ?? '').toString().isNotEmpty) Text('परिचय: ${d['about']}'),
          Text('स्थिति: $status'),
          Wrap(spacing: 6, children: [
            TextButton(onPressed: () => _update('marriageProfiles', doc.id, {'status':'approved'}), child: const Text('मंजूर')),
            TextButton(onPressed: () => _update('marriageProfiles', doc.id, {'status':'rejected'}), child: const Text('अस्वीकृत')),
            TextButton(onPressed: () => _update('marriageProfiles', doc.id, {'status':'contacted'}), child: const Text('संपर्क किया')),
          ]),
          const Text('निजी रिकॉर्ड • ग्राहक सूची में सार्वजनिक नहीं', style: TextStyle(fontSize: 11, color: AppTheme.emerald)),
        ])));
      });
    },
  );
}
