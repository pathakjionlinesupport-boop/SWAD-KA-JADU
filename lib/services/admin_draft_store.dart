import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminDraft {
  const AdminDraft({required this.id, required this.title, required this.details, required this.category, required this.cost, required this.costType, required this.createdAt, this.status = 'pending', this.sourceCommandId, this.agentName, this.variantOfDraftId, this.imagePath, this.actionPayload});
  final String id;
  final String title;
  final String details;
  final String category;
  final String cost;
  final String costType;
  final DateTime createdAt;
  final String status;
  final String? sourceCommandId;
  final String? agentName;
  final String? variantOfDraftId;
  final String? imagePath;
  final Map<String, dynamic>? actionPayload;

  AdminDraft copyWith({String? status}) => AdminDraft(id: id, title: title, details: details, category: category, cost: cost, costType: costType, createdAt: createdAt, status: status ?? this.status, sourceCommandId: sourceCommandId, agentName: agentName, variantOfDraftId: variantOfDraftId, imagePath: imagePath, actionPayload: actionPayload);
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'details': details, 'category': category, 'cost': cost, 'costType': costType, 'createdAt': createdAt.toIso8601String(), 'status': status, 'sourceCommandId': sourceCommandId, 'agentName': agentName, 'variantOfDraftId': variantOfDraftId, 'imagePath': imagePath, 'actionPayload': actionPayload};
  factory AdminDraft.fromJson(Map<String, dynamic> json) => AdminDraft(
    id: json['id'] as String,
    title: json['title'] as String,
    details: json['details'] as String,
    category: json['category'] as String,
    cost: json['cost'] as String,
    costType: json['costType'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    status: json['status'] as String? ?? 'pending',
    sourceCommandId: json['sourceCommandId'] as String?,
    agentName: json['agentName'] as String?,
    variantOfDraftId: json['variantOfDraftId'] as String?,
    imagePath: json['imagePath'] as String?,
    actionPayload: json['actionPayload'] is Map ? Map<String, dynamic>.from(json['actionPayload'] as Map) : null,
  );
}

class AdminDraftStore {
  AdminDraftStore._();
  static final AdminDraftStore instance = AdminDraftStore._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'swad_admin_drafts_v1';

  Future<List<AdminDraft>> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final allDrafts = decoded.map((item) => AdminDraft.fromJson(item as Map<String, dynamic>)).toList();
      // Rejected drafts are not part of history; retain pending and applied records only.
      final drafts = allDrafts.where((draft) => draft.status != 'rejected').toList();
      if (drafts.length != allDrafts.length) {
        await _storage.write(key: _key, value: jsonEncode(drafts.where((draft) => draft.status != 'rejected').map((draft) => draft.toJson()).toList()));
      }
      drafts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return drafts;
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<AdminDraft> drafts) async {
    await _storage.write(key: _key, value: jsonEncode(drafts.map((draft) => draft.toJson()).toList()));
  }

  Future<void> add(AdminDraft draft) async {
    final drafts = await load();
    drafts.insert(0, draft);
    await save(drafts);
  }

  Future<void> update(AdminDraft updated) async {
    final drafts = await load();
    final index = drafts.indexWhere((draft) => draft.id == updated.id);
    if (index >= 0) {
      drafts[index] = updated;
      await save(drafts);
    }
  }

  Future<void> delete(String id) async {
    final drafts = await load();
    final removed = drafts.where((draft) => draft.id == id).toList();
    drafts.removeWhere((draft) => draft.id == id);
    await save(drafts);
    for (final draft in removed) {
      final path = draft.imagePath;
      if (path != null && path.isNotEmpty) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    }
  }
}
