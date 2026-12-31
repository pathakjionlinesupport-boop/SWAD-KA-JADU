import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DailyTopicCatalogService {
  DailyTopicCatalogService._();
  static final instance = DailyTopicCatalogService._();
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null || user.emailVerified != true) throw StateError('सत्यापित Admin सत्र जरूरी है।');
  }

  Stream<Map<String, Map<String, dynamic>>> watchOverrides() =>
    _db.collection('dailyTopicSettings').snapshots().map((snapshot) => {
      for (final doc in snapshot.docs) doc.id: doc.data(),
    });

  Future<void> setEnabled(String topicId, bool enabled) async {
    await _requireAdmin();
    if (topicId.trim().isEmpty || topicId.length > 100) throw ArgumentError('Topic ID अमान्य है।');
    await _db.collection('dailyTopicSettings').doc(topicId).set({
      'enabled': enabled, 'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final check = await _db.collection('dailyTopicSettings').doc(topicId).get();
    if (check.data()?['enabled'] != enabled) throw StateError('Topic की स्थिति सत्यापित नहीं हुई।');
  }

  Future<void> setContent(String topicId, String content) async {
    await _requireAdmin();
    final clean = content.trim();
    if (topicId.trim().isEmpty || clean.length > 4000) throw ArgumentError('Topic सामग्री 4,000 अक्षरों से कम रखें।');
    await _db.collection('dailyTopicSettings').doc(topicId).set({
      'content': clean, 'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final check = await _db.collection('dailyTopicSettings').doc(topicId).get();
    if ((check.data()?['content'] ?? '') != clean) throw StateError('Topic सामग्री सत्यापित नहीं हुई।');
  }
}
