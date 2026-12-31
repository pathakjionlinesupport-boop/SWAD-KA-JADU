import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
    id: json['id'] as String, title: json['title'] as String, details: json['details'] as String,
    category: json['category'] as String, cost: json['cost'] as String, costType: json['costType'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String), status: json['status'] as String? ?? 'pending',
    sourceCommandId: json['sourceCommandId'] as String?, agentName: json['agentName'] as String?,
    variantOfDraftId: json['variantOfDraftId'] as String?, imagePath: json['imagePath'] as String?,
    actionPayload: json['actionPayload'] is Map ? Map<String, dynamic>.from(json['actionPayload'] as Map) : null,
  );
}

class AdminTrashEntry {
  const AdminTrashEntry({required this.id, required this.draft, required this.trashedAt, required this.expiresAt});
  final String id;
  final AdminDraft draft;
  final DateTime trashedAt;
  final DateTime expiresAt;
  Map<String, dynamic> toJson() => {
    'id': id, 'draft': draft.toJson(), 'trashedAt': trashedAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
  };
  factory AdminTrashEntry.fromJson(Map<String, dynamic> json) => AdminTrashEntry(
    id: json['id'] as String,
    draft: AdminDraft.fromJson(Map<String, dynamic>.from(json['draft'] as Map)),
    trashedAt: DateTime.parse(json['trashedAt'] as String),
    expiresAt: DateTime.parse(json['expiresAt'] as String),
  );
}

class AdminDraftStore {
  AdminDraftStore._();
  static final AdminDraftStore instance = AdminDraftStore._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'swad_admin_drafts_v1';
  static const String _trashKey = 'swad_admin_trash_v1';
  static const Duration retention = Duration(days: 30);
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool get _canUseCloud => FirebaseAuth.instance.currentUser?.emailVerified == true;


  Future<List<AdminTrashEntry>> _readTrash() async {
    final raw = await _storage.read(key: _trashKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List).map((e) => AdminTrashEntry.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      throw StateError('कूड़ादान का डेटा पढ़ा नहीं जा सका; सुरक्षा के लिए इसे overwrite नहीं किया गया।');
    }
  }

  Future<void> _saveTrash(List<AdminTrashEntry> entries) async {
    await _storage.write(key: _trashKey, value: jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  Future<void> purgeExpired() async {
    final entries = await _readTrash();
    final now = DateTime.now().toUtc();
    final expired = entries.where((e) => !e.expiresAt.isAfter(now)).toList();
    if (expired.isEmpty) return;
    await _saveTrash(entries.where((e) => e.expiresAt.isAfter(now)).toList());
    for (final entry in expired) {
      final path = entry.draft.imagePath;
      if (path != null && path.isNotEmpty) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    }
  }

  Future<List<AdminTrashEntry>> trashEntries() async {
    await purgeExpired();
    final entries = await _readTrash();
    entries.sort((a, b) => b.trashedAt.compareTo(a.trashedAt));
    return entries;
  }

  Future<List<AdminDraft>> load() async {
    await purgeExpired();
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final allDrafts = decoded.map((item) => AdminDraft.fromJson(item as Map<String, dynamic>)).toList();
      // Migrate old rejected records into Trash rather than permanently dropping them.
      final rejected = allDrafts.where((draft) => draft.status == 'rejected').toList();
      if (rejected.isNotEmpty) {
        final trash = await _readTrash();
        final known = trash.map((e) => e.id).toSet();
        final now = DateTime.now().toUtc();
        for (final draft in rejected.where((d) => !known.contains(d.id))) {
          trash.add(AdminTrashEntry(id: draft.id, draft: draft, trashedAt: now, expiresAt: now.add(retention)));
        }
        await _saveTrash(trash);
      }
      final drafts = allDrafts.where((draft) => draft.status != 'rejected').toList();
      if (drafts.length != allDrafts.length) {
        await _storage.write(key: _key, value: jsonEncode(drafts.map((draft) => draft.toJson()).toList()));
      }
      if (_canUseCloud) {
        final cloud = await _db.collection('localAdminDrafts').get();
        final byId = <String, AdminDraft>{for (final draft in drafts) draft.id: draft};
        for (final doc in cloud.docs) {
          try {
            final data = Map<String, dynamic>.from(doc.data());
            data['id'] ??= doc.id;
            byId[doc.id] = AdminDraft.fromJson(data);
          } catch (_) {
            throw StateError('Cloud Draft ${doc.id} सुरक्षित रूप से पढ़ा नहीं जा सका।');
          }
        }
        drafts
          ..clear()
          ..addAll(byId.values);
      }
      drafts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return drafts;
    } catch (error) {
      if (error is StateError) rethrow;
      throw StateError('Draft Box का डेटा सुरक्षित रूप से पढ़ा नहीं जा सका।');
    }
  }

  Future<void> save(List<AdminDraft> drafts) async {
    // Cloud-backed Audit Drafts stay in localAdminDrafts; do not duplicate
    // them into device-local storage when a manual Draft is saved.
    final localOnly = drafts.where((draft) => !RegExp(r'^[a-f0-9]{32}$').hasMatch(draft.id)).toList();
    await _storage.write(key: _key, value: jsonEncode(localOnly.map((draft) => draft.toJson()).toList()));
  }

  Future<void> add(AdminDraft draft) async {
    final drafts = await load();
    if (drafts.any((item) => item.id == draft.id)) throw StateError('यह Draft ID पहले से मौजूद है।');
    drafts.insert(0, draft);
    await save(drafts);
  }

  Future<void> update(AdminDraft updated) async {
    final drafts = await load();
    final index = drafts.indexWhere((draft) => draft.id == updated.id);
    if (index >= 0) {
      drafts[index] = updated;
      await save(drafts.where((draft) => !RegExp(r'^[a-f0-9]{32}$').hasMatch(draft.id)).toList());
    }
    if (_canUseCloud) {
      final ref = _db.collection('localAdminDrafts').doc(updated.id);
      if ((await ref.get()).exists) await ref.set(updated.toJson(), SetOptions(merge: true));
    }
  }

  /// Backward-compatible delete entry point now routes to reversible Trash.
  Future<void> delete(String id) => trash(id);

  Future<void> trash(String id) async {
    final drafts = await load();
    final matches = drafts.where((draft) => draft.id == id).toList();
    if (matches.length != 1) throw StateError('Draft कूड़ादान में भेजने के लिए एक बार ही मिलना चाहिए।');
    final draft = matches.single;
    final now = DateTime.now().toUtc();
    final entries = await _readTrash();
    if (entries.any((entry) => entry.id == id)) throw StateError('यह Draft पहले से कूड़ादान में है।');
    entries.add(AdminTrashEntry(id: id, draft: draft, trashedAt: now, expiresAt: now.add(retention)));
    await _saveTrash(entries);
    drafts.removeWhere((item) => item.id == id);
    await save(drafts.where((item) => !RegExp(r'^[a-f0-9]{32}$').hasMatch(item.id)).toList());
    if (_canUseCloud) {
      final cloudRef = _db.collection('localAdminDrafts').doc(id);
      if ((await cloudRef.get()).exists) await cloudRef.delete();
    }
  }

  Future<void> restoreSnapshot(Map<String, dynamic> json) async {
    final draft = AdminDraft.fromJson(json);
    final drafts = await load();
    if (drafts.any((item) => item.id == draft.id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, draft.copyWith(status: 'pending'));
    await save(drafts);
    final entries = await _readTrash();
    entries.removeWhere((entry) => entry.id == draft.id);
    await _saveTrash(entries);
  }

  Future<void> restore(String id) async {
    await purgeExpired();
    final entries = await _readTrash();
    final matches = entries.where((entry) => entry.id == id).toList();
    if (matches.length != 1) throw StateError('यह रिकॉर्ड कूड़ादान में उपलब्ध नहीं है या 30 दिन पूरे हो चुके हैं।');
    final drafts = await load();
    if (drafts.any((draft) => draft.id == id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, matches.single.draft.copyWith(status: 'pending'));
    await save(drafts);
    entries.removeWhere((entry) => entry.id == id);
    await _saveTrash(entries);
  }
}
).hasMatch(draft.id)).toList();
    await _storage.write(key: _key, value: jsonEncode(localOnly.map((draft) => draft.toJson()).toList()));
  }

  Future<void> add(AdminDraft draft) async {
    final drafts = await load();
    if (drafts.any((item) => item.id == draft.id)) throw StateError('यह Draft ID पहले से मौजूद है।');
    drafts.insert(0, draft);
    await save(drafts);
  }

  Future<void> update(AdminDraft updated) async {
    final drafts = await load();
    final index = drafts.indexWhere((draft) => draft.id == updated.id);
    if (index >= 0) {
      drafts[index] = updated;
      await save(drafts.where((draft) => !draft.id.startsWith('audit_')).toList());
    }
    if (_canUseCloud) {
      final ref = _db.collection('localAdminDrafts').doc(updated.id);
      if ((await ref.get()).exists) await ref.set(updated.toJson(), SetOptions(merge: true));
    }
  }

  /// Backward-compatible delete entry point now routes to reversible Trash.
  Future<void> delete(String id) => trash(id);

  Future<void> trash(String id) async {
    final drafts = await load();
    final matches = drafts.where((draft) => draft.id == id).toList();
    if (matches.length != 1) throw StateError('Draft कूड़ादान में भेजने के लिए एक बार ही मिलना चाहिए।');
    final draft = matches.single;
    final now = DateTime.now().toUtc();
    final entries = await _readTrash();
    if (entries.any((entry) => entry.id == id)) throw StateError('यह Draft पहले से कूड़ादान में है।');
    entries.add(AdminTrashEntry(id: id, draft: draft, trashedAt: now, expiresAt: now.add(retention)));
    await _saveTrash(entries);
    drafts.removeWhere((item) => item.id == id);
    await save(drafts.where((item) => !item.id.startsWith('audit_')).toList());
    if (_canUseCloud) {
      final cloudRef = _db.collection('localAdminDrafts').doc(id);
      if ((await cloudRef.get()).exists) await cloudRef.delete();
    }
  }

  Future<void> restoreSnapshot(Map<String, dynamic> json) async {
    final draft = AdminDraft.fromJson(json);
    final drafts = await load();
    if (drafts.any((item) => item.id == draft.id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, draft.copyWith(status: 'pending'));
    await save(drafts);
    final entries = await _readTrash();
    entries.removeWhere((entry) => entry.id == draft.id);
    await _saveTrash(entries);
  }

  Future<void> restore(String id) async {
    await purgeExpired();
    final entries = await _readTrash();
    final matches = entries.where((entry) => entry.id == id).toList();
    if (matches.length != 1) throw StateError('यह रिकॉर्ड कूड़ादान में उपलब्ध नहीं है या 30 दिन पूरे हो चुके हैं।');
    final drafts = await load();
    if (drafts.any((draft) => draft.id == id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, matches.single.draft.copyWith(status: 'pending'));
    await save(drafts);
    entries.removeWhere((entry) => entry.id == id);
    await _saveTrash(entries);
  }
}
).hasMatch(item.id)).toList());
    if (_canUseCloud) {
      final cloudRef = _db.collection('localAdminDrafts').doc(id);
      if ((await cloudRef.get()).exists) await cloudRef.delete();
    }
  }

  Future<void> restoreSnapshot(Map<String, dynamic> json) async {
    final draft = AdminDraft.fromJson(json);
    final drafts = await load();
    if (drafts.any((item) => item.id == draft.id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, draft.copyWith(status: 'pending'));
    await save(drafts);
    final entries = await _readTrash();
    entries.removeWhere((entry) => entry.id == draft.id);
    await _saveTrash(entries);
  }

  Future<void> restore(String id) async {
    await purgeExpired();
    final entries = await _readTrash();
    final matches = entries.where((entry) => entry.id == id).toList();
    if (matches.length != 1) throw StateError('यह रिकॉर्ड कूड़ादान में उपलब्ध नहीं है या 30 दिन पूरे हो चुके हैं।');
    final drafts = await load();
    if (drafts.any((draft) => draft.id == id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, matches.single.draft.copyWith(status: 'pending'));
    await save(drafts);
    entries.removeWhere((entry) => entry.id == id);
    await _saveTrash(entries);
  }
}
).hasMatch(draft.id)).toList();
    await _storage.write(key: _key, value: jsonEncode(localOnly.map((draft) => draft.toJson()).toList()));
  }

  Future<void> add(AdminDraft draft) async {
    final drafts = await load();
    if (drafts.any((item) => item.id == draft.id)) throw StateError('यह Draft ID पहले से मौजूद है।');
    drafts.insert(0, draft);
    await save(drafts);
  }

  Future<void> update(AdminDraft updated) async {
    final drafts = await load();
    final index = drafts.indexWhere((draft) => draft.id == updated.id);
    if (index >= 0) {
      drafts[index] = updated;
      await save(drafts.where((draft) => !draft.id.startsWith('audit_')).toList());
    }
    if (_canUseCloud) {
      final ref = _db.collection('localAdminDrafts').doc(updated.id);
      if ((await ref.get()).exists) await ref.set(updated.toJson(), SetOptions(merge: true));
    }
  }

  /// Backward-compatible delete entry point now routes to reversible Trash.
  Future<void> delete(String id) => trash(id);

  Future<void> trash(String id) async {
    final drafts = await load();
    final matches = drafts.where((draft) => draft.id == id).toList();
    if (matches.length != 1) throw StateError('Draft कूड़ादान में भेजने के लिए एक बार ही मिलना चाहिए।');
    final draft = matches.single;
    final now = DateTime.now().toUtc();
    final entries = await _readTrash();
    if (entries.any((entry) => entry.id == id)) throw StateError('यह Draft पहले से कूड़ादान में है।');
    entries.add(AdminTrashEntry(id: id, draft: draft, trashedAt: now, expiresAt: now.add(retention)));
    await _saveTrash(entries);
    drafts.removeWhere((item) => item.id == id);
    await save(drafts.where((item) => !item.id.startsWith('audit_')).toList());
    if (_canUseCloud) {
      final cloudRef = _db.collection('localAdminDrafts').doc(id);
      if ((await cloudRef.get()).exists) await cloudRef.delete();
    }
  }

  Future<void> restoreSnapshot(Map<String, dynamic> json) async {
    final draft = AdminDraft.fromJson(json);
    final drafts = await load();
    if (drafts.any((item) => item.id == draft.id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, draft.copyWith(status: 'pending'));
    await save(drafts);
    final entries = await _readTrash();
    entries.removeWhere((entry) => entry.id == draft.id);
    await _saveTrash(entries);
  }

  Future<void> restore(String id) async {
    await purgeExpired();
    final entries = await _readTrash();
    final matches = entries.where((entry) => entry.id == id).toList();
    if (matches.length != 1) throw StateError('यह रिकॉर्ड कूड़ादान में उपलब्ध नहीं है या 30 दिन पूरे हो चुके हैं।');
    final drafts = await load();
    if (drafts.any((draft) => draft.id == id)) throw StateError('इसी ID का Draft पहले से मौजूद है; overwrite नहीं किया गया।');
    drafts.insert(0, matches.single.draft.copyWith(status: 'pending'));
    await save(drafts);
    entries.removeWhere((entry) => entry.id == id);
    await _saveTrash(entries);
  }
}
