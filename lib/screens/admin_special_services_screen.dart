import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AdminSpecialServicesScreen extends StatefulWidget {
  const AdminSpecialServicesScreen({super.key});
  @override State<AdminSpecialServicesScreen> createState() => _AdminSpecialServicesScreenState();
}
class _AdminSpecialServicesScreenState extends State<AdminSpecialServicesScreen> {
  int _tab = 0;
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
          ButtonSegment(value: 2, label: Text('विवाह परिचय'), icon: Icon(Icons.favorite_outline)),
        ],
        selected: {_tab}, onSelectionChanged: (s) => setState(() => _tab = s.first),
      )),
      Expanded(child: _tab == 0 ? _bookings() : _tab == 1 ? _workers() : _marriage()),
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
          Text('स्थिति: $status', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.emerald)),
          Wrap(spacing: 6, children: [
            TextButton(onPressed: () => _update('specialServiceBookings', doc.id, {'bookingStatus':'contacted'}), child: const Text('संपर्क किया')),
            TextButton(onPressed: () => _update('specialServiceBookings', doc.id, {'bookingStatus':'confirmed'}), child: const Text('कन्फर्म')),
            TextButton(onPressed: () => _update('specialServiceBookings', doc.id, {'bookingStatus':'completed'}), child: const Text('पूरा')),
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
          Text('फीस: ${d['expectedRate'] ?? 'बातचीत से'} • स्थिति: $status'),
          Wrap(spacing: 6, children: [
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'status':'approved'}), child: const Text('मंजूर')),
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'status':'rejected'}), child: const Text('अस्वीकृत')),
            TextButton(onPressed: () => _update('serviceWorkers', doc.id, {'status':'paused'}), child: const Text('रोकें')),
          ]),
        ])));
      });
    },
  );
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
