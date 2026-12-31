import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CategoryVisibilityStore {
  CategoryVisibilityStore._();
  static final CategoryVisibilityStore instance = CategoryVisibilityStore._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'swad_category_visibility_v1';
  static const Set<String> categoryIds = {'breakfast', 'indian', 'fast_food', 'chinese', 'south_indian', 'snacks', 'chaat_street_food', 'paratha_kulcha'};
  final ValueNotifier<Set<String>> visible = ValueNotifier<Set<String>>({...categoryIds});

  Future<void> load() async {
    String? raw;
    try {
      raw = await _storage.read(key: _key);
    } catch (_) {
      // Widget tests may not register the native secure-storage plugin.
      // Keep the safe default (all categories visible) in that environment.
      return;
    }
    if (raw == null) return;
    try {
      final decoded = (jsonDecode(raw) as List<dynamic>).whereType<String>().toSet();
      visible.value = decoded.intersection(categoryIds);
    } catch (_) {
      visible.value = {...categoryIds};
    }
  }

  Future<bool> setVisible(String id, bool enabled) async {
    if (!categoryIds.contains(id)) return false;
    final next = {...visible.value};
    if (enabled) { next.add(id); } else {
      if (next.length <= 1) return false;
      next.remove(id);
    }
    visible.value = next;
    await _storage.write(key: _key, value: jsonEncode(next.toList()));
    return true;
  }
}
