import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Append-only operational diary. Never pass secrets, PINs, tokens or keys here.
/// Local encrypted fallback keeps the PR phone-test usable until the new Firestore
/// rule is deployed; queued local entries sync to Firestore when access is available.
class IntelligentDiaryService {
  IntelligentDiaryService._();
  static final instance = IntelligentDiaryService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _collection = 'adminIntelligentDiary';
  static const _localKey = 'seva_sangam_intelligent_diary_queue_v1';
  static const _storage = FlutterSecureStorage();

  String _safe(String value, {int max = 1200}) {
    var text = value.replaceAll(RegExp(r'(AIza[0-9A-Za-z_-]{20,}|gh[pousr]_[A-Za-z0-9_]{20,}|Bearer\s+\S+)', caseSensitive: false), '[गोपनीय मान हटाया]');
    text = text.replaceAll(RegExp(r'\b\d{6,12}\b'), '[गोपनीय कोड हटाया]');
    text = text.replaceAll(RegExp(r'(PIN|TOKEN|API[_ -]?KEY|SECRET)\s*[:=]\s*\S+', caseSensitive: false), '[गोपनीय विवरण हटाया]');
    return text.length <= max ? text : text.substring(0, max);
  }

  Future<Map<String, dynamic>> _makeEntry({
    required String action, required String how, required String why,
    required String result, required String status, int workDone = 1,
    int workRemaining = 0, String? actor, Map<String, dynamic>? safeDetails,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';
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
    return {
      'action': _safe(action, max: 180),
      'how': _safe(how, max: 300),
      'who': _safe(actor ?? (email.isEmpty ? 'Intelligent/System' : email), max: 160),
      'why': _safe(why, max: 500),
      'result': _safe(result, max: 800),
      'status': status == 'success' || status == 'failed' || status == 'pending' ? status : 'failed',
      'workDone': workDone < 0 ? 0 : workDone,
      'workRemaining': workRemaining < 0 ? 0 : workRemaining,
      'details': safe,
      'schemaVersion': 1,
    };
  }

  Future<void> record({
    required String action, required String how, required String why,
    required String result, required String status, int workDone = 1,
    int workRemaining = 0, String? actor, Map<String, dynamic>? safeDetails,
  }) async {
    final entry = await _makeEntry(action: action, how: how, why: why, result: result,
      status: status, workDone: workDone, workRemaining: workRemaining,
      actor: actor, safeDetails: safeDetails);
    try {
      await _db.collection(_collection).add({...entry, 'createdAt': FieldValue.serverTimestamp()});
      await _flushLocalQueue();
    } catch (error) {
      await _appendLocal(entry);
      debugPrint('Intelligent diary stored in encrypted local queue: $error');
    }
  }

  Future<void> _appendLocal(Map<String, dynamic> entry) async {
    try {
      final raw = await _storage.read(key: _localKey);
      final rows = raw == null ? <dynamic>[] : jsonDecode(raw) as List<dynamic>;
      rows.add({...entry, 'createdAtLocal': DateTime.now().toIso8601String()});
      final keep = rows.length > 200 ? rows.sublist(rows.length - 200) : rows;
      await _storage.write(key: _localKey, value: jsonEncode(keep));
    } catch (error) {
      debugPrint('Intelligent diary local queue write failed: $error');
    }
  }

  Future<List<Map<String, dynamic>>> _readLocal() async {
    try {
      final raw = await _storage.read(key: _localKey);
      if (raw == null) return <Map<String, dynamic>>[];
      final rows = jsonDecode(raw) as List<dynamic>;
      return rows.map((e) {
        final item = Map<String, dynamic>.from(e as Map);
        item['createdAt'] = item['createdAtLocal'];
        return item;
      }).toList();
    } catch (error) {
      debugPrint('Intelligent diary local queue read failed: $error');
      return <Map<String, dynamic>>[];
    }
  }

  Future<void> _flushLocalQueue() async {
    final raw = await _storage.read(key: _localKey);
    if (raw == null) return;
    final rows = jsonDecode(raw) as List<dynamic>;
    final pending = <dynamic>[];
    for (final rawEntry in rows) {
      final entry = Map<String, dynamic>.from(rawEntry as Map)..remove('createdAtLocal');
      try {
        await _db.collection(_collection).add({...entry, 'createdAt': FieldValue.serverTimestamp()});
      } catch (_) {
        pending.add(rawEntry);
      }
    }
    if (pending.isEmpty) {
      await _storage.delete(key: _localKey);
    } else {
      await _storage.write(key: _localKey, value: jsonEncode(pending));
    }
  }

  Future<List<Map<String, dynamic>>> readRecent({int limit = 100}) async {
    final safeLimit = limit.clamp(1, 200).toInt();
    try {
      await _flushLocalQueue();
      final snapshot = await _db.collection(_collection).orderBy('createdAt', descending: true)
          .limit(safeLimit).get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList(growable: false);
    } catch (error) {
      debugPrint('Intelligent diary Firestore read unavailable; using encrypted local queue: $error');
      final local = await _readLocal();
      local.sort((a, b) => (b['createdAt'] ?? '').toString().compareTo((a['createdAt'] ?? '').toString()));
      return local.take(safeLimit).toList(growable: false);
    }
  }
}
