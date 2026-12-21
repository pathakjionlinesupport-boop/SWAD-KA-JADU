import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AdminTravelBookingsScreen extends StatelessWidget {
  const AdminTravelBookingsScreen({super.key});

  Future<void> _setStatus(BuildContext context, String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('haridwarTravelBookings').doc(id).update({
        'bookingStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('बुकिंग स्थिति अपडेट हो गई।')));
    } catch (e) {
      debugPrint('Travel booking status update failed: $e');
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('स्थिति अपडेट नहीं हुई। नियम और इंटरनेट जाँचें।')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('यात्रा बुकिंग अनुरोध')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('haridwarTravelBookings').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('रिकॉर्ड नहीं खुल सके। Firestore नियम और कनेक्शन जाँचें।')));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('अभी कोई यात्रा बुकिंग अनुरोध नहीं है।'));
        return ListView.separated(
          padding: const EdgeInsets.all(12), itemCount: docs.length, separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = docs[index], data = doc.data();
            final vehicle = data['bookingType'] == 'vehicle';
            final status = data['bookingStatus'] as String? ?? 'pending';
            final start = (data['startDate'] as Timestamp?)?.toDate();
            final end = (data['endDate'] as Timestamp?)?.toDate();
            String date(DateTime? d) => d == null ? '—' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
            return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(vehicle ? Icons.local_taxi_rounded : Icons.hotel_rounded, color: AppTheme.adaptiveTextColor(AppTheme.emerald)),
                const SizedBox(width: 8),
                Expanded(child: Text(vehicle ? 'लोकल गाड़ी' : 'कमरा', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                Chip(label: Text(status == 'pending' ? 'नया अनुरोध' : status == 'confirmed' ? 'पुष्ट' : status == 'rejected' ? 'रद्द' : status)),
              ]),
              Text('${data['customerName'] ?? '—'} • ${data['customerPhone'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(vehicle
                ? '${data['vehicleType']} • ${data['pickupLocation']} → ${data['dropLocation']}'
                : '${data['roomType']} • ${data['roomCount']} कमरे'),
              Text(vehicle ? 'तारीख: ${date(start)} • समय: ${data['travelTime']} • यात्री: ${data['peopleCount']}' : 'चेक-इन: ${date(start)} • चेक-आउट: ${date(end)}'),
              if ((data['notes'] as String? ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text('नोट: ${data['notes']}')),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                OutlinedButton(onPressed: status == 'confirmed' ? null : () => _setStatus(context, doc.id, 'confirmed'), child: const Text('पुष्ट करें')),
                OutlinedButton(onPressed: status == 'rejected' ? null : () => _setStatus(context, doc.id, 'rejected'), child: const Text('रद्द करें')),
                TextButton(onPressed: status == 'pending' ? null : () => _setStatus(context, doc.id, 'pending'), child: const Text('लंबित रखें')),
              ]),
            ])));
          },
        );
      },
    ),
  );
}
