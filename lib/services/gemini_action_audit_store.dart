import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GeminiActionAuditStore {
  GeminiActionAuditStore._();
  static final GeminiActionAuditStore instance = GeminiActionAuditStore._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'swad_gemini_action_audit_v1';

  Future<List<Map<String, dynamic>>> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> record({
    required String action,
    required Map<String, dynamic> arguments,
    required Map<String, dynamic> result,
    required bool success,
    required DateTime startedAt,
  }) async {
    try {
      final entries = await load();
      entries.insert(0, {
        'action': action,
        'timestamp': DateTime.now().toIso8601String(),
        'durationMs': DateTime.now().difference(startedAt).inMilliseconds,
        'arguments': _safeMap(arguments),
        'result': _safeMap(result),
        'success': success,
        'scope': 'local_device',
      });
      if (entries.length > 100) entries.removeRange(100, entries.length);
      await _storage.write(key: _key, value: jsonEncode(entries));
    } catch (_) {
      // Audit storage failure must never interrupt an otherwise permitted action.
    }
  }

  Map<String, dynamic> _safeMap(Map<String, dynamic> input) {
    final output = <String, dynamic>{};
    for (final entry in input.entries) {
      if (RegExp(r'(api.?key|password|passwd|secret|token|authorization|pin)', caseSensitive: false).hasMatch(entry.key)) {
        output[entry.key] = '[REDACTED]';
      } else {
        output[entry.key] = _safeValue(entry.value);
      }
    }
    return output;
  }

  dynamic _safeValue(dynamic value) {
    if (value is Map) return _safeMap(Map<String, dynamic>.from(value));
    if (value is List) return value.map(_safeValue).toList();
    if (value is String) return value.length > 500 ? '${value.substring(0, 500)}…' : value;
    if (value is num || value is bool || value == null) return value;
    return value.toString();
  }
}
