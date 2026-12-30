import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

class IntelligentDiaryService {
  IntelligentDiaryService._();
  static final instance = IntelligentDiaryService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _collection = 'adminIntelligentDiary';

  String _safe(String value, {int max = 1200}) {
    var text = value.replaceAll(RegExp(r'(AIza[0-9A-Za-z_-]{20,}|gh[pousr]_[A-Za-z0-9_]{20,}|Bearer\s+\S+)', caseSensitive: false), '[गोपनीय मान हटाया]');
    text = text.replaceAll(RegExp(r'\b\d{6,12}\b'), '[गोपनीय कोड हटाया]');
    text = text.replaceAll(RegExp(r'(PIN|TOKEN|API[_ -]?KEY|SECRET)\s*[:=]\s*\S+', caseSensitive: false), '[गोपनीय विवरण हटाया]');
    return text.length <= max ? text : text.substring(0, max);
  }

  Future<void> record({required String action, required String how, required String why,
    required String result, required String status, int workDone = 1, int workRemaining = 0,
    String? actor, Map<String, dynamic>? safeDetails}) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';
    final actorName = actor ?? (email.isEmpty ? 'Intelligent/System' : email);
    final safe = <String, dynamic>{};
    if (safeDetails != null) {
      for (final entry in safeDetails.entries) {
        final key = entry.key.toLowerCase();
        if (key.contains('pin') || key.contains('key') || key.contains('token') ||
            key.contains('secret') || key.contains('password') || key.contains('authorization')) continue;
        final value = entry.value;
        if (value is String) safe[entry.key] = _safe(value, max: 300);
        else if (value is num || value is bool || value == null) safe[entry.key] = value;
      }
    }
    try {
      await _db.collection(_collection).add({
        'action': _safe(action, max: 180), 'how': _safe(how, max: 300),
        'who': _safe(actorName, max: 160), 'why': _safe(why, max: 500),
        'result': _safe(result, max: 800),
        'status': status == 'success' || status == 'failed' || status == 'pending' ? status : 'failed',
        'workDone': workDone < 0 ? 0 : workDone, 'workRemaining': workRemaining < 0 ? 0 : workRemaining,
        'details': safe, 'createdAt': FieldValue.serverTimestamp(), 'schemaVersion': 1,
      });
    } catch (error) {
      // Diary is non-blocking: an audit-write issue must never undo or misreport the real operation.
      debugPrint('Intelligent diary append failed: $error');
    }
  }

  Future<List<Map<String, dynamic>>> readRecent({int limit = 100}) async {
    final snapshot = await _db.collection(_collection).orderBy('createdAt', descending: true)
        .limit(limit.clamp(1, 200).toInt()).get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList(growable: false);
  }
}
