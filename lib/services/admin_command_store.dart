import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminCommand {
  const AdminCommand({required this.id, required this.text, required this.createdAt, this.sentToDraft = false});
  final String id;
  final String text;
  final DateTime createdAt;
  final bool sentToDraft;

  AdminCommand copyWith({bool? sentToDraft}) => AdminCommand(
    id: id, text: text, createdAt: createdAt,
    sentToDraft: sentToDraft ?? this.sentToDraft,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'text': text, 'createdAt': createdAt.toIso8601String(),
    'sentToDraft': sentToDraft,
  };

  factory AdminCommand.fromJson(Map<String, dynamic> json) => AdminCommand(
    id: json['id'] as String,
    text: json['text'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    sentToDraft: json['sentToDraft'] as bool? ?? false,
  );
}

class AdminCommandStore {
  AdminCommandStore._();
  static final AdminCommandStore instance = AdminCommandStore._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'swad_admin_commands_v1';

  // Retain exactly three calendar months, clamping dates such as the 31st.
  DateTime _retentionCutoff(DateTime now) {
    final monthStart = DateTime(now.year, now.month - 3, 1);
    final lastDay = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final day = now.day > lastDay ? lastDay : now.day;
    return DateTime(
      monthStart.year, monthStart.month, day,
      now.hour, now.minute, now.second, now.millisecond, now.microsecond,
    );
  }

  Future<List<AdminCommand>> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded.map((e) => AdminCommand.fromJson(e as Map<String, dynamic>)).toList();
      final cutoff = _retentionCutoff(DateTime.now());
      final originalLength = items.length;
      items.removeWhere((item) => item.createdAt.isBefore(cutoff));
      if (items.length != originalLength) {
        await save(items);
      }
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<AdminCommand> items) async {
    await _storage.write(key: _key, value: jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  Future<void> add(AdminCommand item) async {
    final items = await load();
    items.insert(0, item);
    await save(items);
  }

  Future<void> update(AdminCommand item) async {
    final items = await load();
    final index = items.indexWhere((e) => e.id == item.id);
    if (index >= 0) {
      items[index] = item;
      await save(items);
    }
  }

  Future<void> delete(String id) async {
    final items = await load();
    items.removeWhere((e) => e.id == id);
    await save(items);
  }

  Future<void> clearAll() async {
    await _storage.delete(key: _key);
  }
}
