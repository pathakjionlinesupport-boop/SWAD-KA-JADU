import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminAiModel {
  const AdminAiModel({required this.id, required this.name, required this.provider, required this.role, required this.capabilities, this.enabled = true});
  final String id;
  final String name;
  final String provider;
  final String role;
  final String capabilities;
  final bool enabled;

  AdminAiModel copyWith({String? name, String? provider, String? role, String? capabilities, bool? enabled}) => AdminAiModel(
    id: id, name: name ?? this.name, provider: provider ?? this.provider,
    role: role ?? this.role, capabilities: capabilities ?? this.capabilities,
    enabled: enabled ?? this.enabled,
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'provider': provider, 'role': role, 'capabilities': capabilities, 'enabled': enabled};
  factory AdminAiModel.fromJson(Map<String, dynamic> json) => AdminAiModel(
    id: json['id'] as String, name: json['name'] as String,
    provider: json['provider'] as String, role: json['role'] as String,
    capabilities: json['capabilities'] as String, enabled: json['enabled'] as bool? ?? true,
  );
}

class AdminAiModelStore {
  AdminAiModelStore._();
  static final AdminAiModelStore instance = AdminAiModelStore._();
  static const _storage = FlutterSecureStorage();
  static const _key = 'swad_admin_ai_models_v1';

  Future<List<AdminAiModel>> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((item) => AdminAiModel.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<AdminAiModel> models) async {
    await _storage.write(key: _key, value: jsonEncode(models.map((model) => model.toJson()).toList()));
  }
}
