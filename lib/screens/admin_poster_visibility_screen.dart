import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/intelligent_diary_service.dart';

class AdminPosterVisibilityScreen extends StatefulWidget {
  const AdminPosterVisibilityScreen({super.key});

  @override
  State<AdminPosterVisibilityScreen> createState() => _AdminPosterVisibilityScreenState();
}

class _AdminPosterVisibilityScreenState extends State<AdminPosterVisibilityScreen> {
  final _ref = FirebaseFirestore.instance.doc('publishedPosters/current');
  bool _saving = false;

  Future<void> _setActive(bool active) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final current = await _ref.get();
      if (!current.exists) throw StateError('अभी कोई प्रकाशित Poster मौजूद नहीं है।');
      await _ref.update({'active': active, 'updatedAt': FieldValue.serverTimestamp()});
      final check = await _ref.get();
      if (check.data()?['active'] != active) {
        throw StateError('Poster की स्थिति दोबारा पढ़कर सत्यापित नहीं हुई।');
      }
      await IntelligentDiaryService.instance.record(
        action: 'Published poster visibility changed',
        how: 'Manual Setting → Poster visibility → publishedPosters/current',
        why: 'मालिक ने ग्राहक स्क्रीन पर Poster दिखाने/छिपाने का निर्णय लिया।',
        result: active ? 'प्रकाशित Poster ग्राहक स्क्रीन पर दिखेगा।' : 'प्रकाशित Poster ग्राहक स्क्रीन से छिपा है।',
        status: 'success',
        safeDetails: {'collection': 'publishedPosters', 'recordId': 'current', 'enabled': active},
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(active ? 'Poster दिखाया जा रहा है।' : 'Poster छिपा दिया गया है।')),
      );
    } catch (error) {
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Published poster visibility change failed',
          how: 'Manual Setting → Poster visibility',
          why: 'Poster की दृश्यता बदलना',
          result: error.toString(),
          status: 'failed',
          workDone: 0,
          workRemaining: 1,
        );
      } catch (_) {}
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Poster की स्थिति नहीं बदली: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Poster दिखाएँ / छिपाएँ')),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _ref.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Poster स्थिति नहीं पढ़ी गई: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final data = snapshot.data!.data();
        if (data == null) return const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('अभी कोई प्रकाशित Poster नहीं है। इस स्क्रीन से Poster बनाया या अपलोड नहीं किया जाता।'),
        ));
        final active = data['active'] == true;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((data['title'] ?? 'प्रकाशित Poster').toString(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(active ? 'स्थिति: ग्राहक स्क्रीन पर दिख रहा है।' : 'स्थिति: ग्राहक स्क्रीन पर छिपा है।'),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('ग्राहक स्क्रीन पर दिखाएँ'),
                value: active,
                onChanged: _saving ? null : _setActive,
              ),
              const Text('यह केवल मौजूदा प्रकाशित Poster की दृश्यता बदलता है। Poster बनाने, बदलने या हटाने का विकल्प यहाँ नहीं है।',
                style: TextStyle(fontSize: 12)),
            ],
          ))),
        ]);
      },
    ),
  );
}
