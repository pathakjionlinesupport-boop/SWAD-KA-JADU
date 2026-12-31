import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'intelligent_diary_service.dart';
import 'admin_draft_store.dart';
import 'owner_security_service.dart';

class FirestoreTrashPreview {
  const FirestoreTrashPreview({required this.collection, required this.id, required this.data, required this.linkedCount, required this.linkedCountComplete});
  final String collection, id;
  final Map<String, dynamic> data;
  final int linkedCount;
  final bool linkedCountComplete;
}

class FirestoreTrashService {
  FirestoreTrashService._();
  static final instance = FirestoreTrashService._();
  static const retentionDays = 30;
  static const _allowedCollections = {
    'products', 'productCategories', 'matchingDrafts', 'serviceMatchProposals',
    'governmentSchemeDrafts', 'governmentSchemes',
  };
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null || user.emailVerified != true) throw StateError('सत्यापित Admin सत्र जरूरी है।');
  }

  Future<FirestoreTrashPreview> preview(String collection, String id) async {
    await _requireAdmin();
    if (!_allowedCollections.contains(collection)) throw ArgumentError('इस रिकॉर्ड प्रकार को Trash में भेजने की अनुमति सूची में नहीं है।');
    final source = await _db.collection(collection).doc(id).get();
    final data = source.data();
    if (data == null) throw StateError('रिकॉर्ड मौजूद नहीं है।');
    final linked = await _linkedCount(collection, id, data);
    return FirestoreTrashPreview(collection: collection, id: id, data: data, linkedCount: linked.$1, linkedCountComplete: linked.$2);
  }

  Future<(int, bool)> _linkedCount(String collection, String id, Map<String, dynamic> data) async {
    if (collection == 'serviceMatchProposals') {
      final bookingCollection = (data['bookingCollection'] ?? '').toString();
      final bookingId = (data['bookingId'] ?? '').toString();
      if (!{'orders','cateringBookings','haridwarTravelBookings','specialServiceBookings'}.contains(bookingCollection) || bookingId.isEmpty) return (0, false);
      final exists = (await _db.collection(bookingCollection).doc(bookingId).get()).exists;
      return (exists ? 1 : 0, true);
    }
    if (collection == 'matchingDrafts') {
      final a = (data['sourceAId'] ?? '').toString();
      final b = (data['sourceBId'] ?? '').toString();
      final snapshots = await Future.wait([
        if (a.isNotEmpty) _db.collection('marriageProfiles').doc(a).get(),
        if (b.isNotEmpty) _db.collection('marriageProfiles').doc(b).get(),
      ]);
      return (snapshots.where((s) => s.exists).length, true);
    }
    if (collection == 'productCategories') {
      final products = await _db.collection('products').where('categoryId', isEqualTo: id).get();
      return (products.docs.length, true);
    }
    if (collection == 'products') {
      final link = await _db.collection('productOrderLinks').doc(id).get();
      if (link.exists && link.data()?['orderCount'] is int) {
        return (link.data()!['orderCount'] as int, true);
      }
      // Legacy orders predate productOrderLinks; inspect them once before
      // allowing deletion so no old order reference is silently ignored.
      final orders = await _db.collection('orders').get();
      var count = 0;
      for (final order in orders.docs) {
        final orderData = order.data();
        final ids = orderData['productIds'];
        final items = orderData['items'];
        if (ids is List && ids.contains(id)) { count++; continue; }
        if (ids == null && items is List && items.whereType<Map>().any((item) => item['name'] == data['name'])) count++;
      }
      return (count, true);
    }
    return (0, true);
  }

  Future<String> moveToTrash(FirestoreTrashPreview preview, {required String pin}) async {
    await _requireAdmin();
    await OwnerSecurityService.instance.verifyPin(pin);
    await OwnerSecurityService.instance.confirmSensitiveAction();
    if (!_allowedCollections.contains(preview.collection)) throw ArgumentError('यह रिकॉर्ड प्रकार Trash allowlist में नहीं है।');
    final sourceRef = _db.collection(preview.collection).doc(preview.id);
    final trashId = '${preview.collection}__${preview.id}';
    final trashRef = _db.collection('adminTrash').doc(trashId);
    final current = await sourceRef.get();
    if (!current.exists) throw StateError('रिकॉर्ड पहले ही हट चुका है।');
    if ((await trashRef.get()).exists) throw StateError('इसी रिकॉर्ड की Trash entry पहले से मौजूद है।');
    final user = _auth.currentUser!;
    final now = DateTime.now().toUtc();
    final batch = _db.batch();
    batch.set(trashRef, {
      'trashId': trashId,
      'sourceCollection': preview.collection,
      'sourceId': preview.id,
      'snapshot': current.data(),
      'deletedBy': user.uid,
      'deletedAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(now.add(const Duration(days: retentionDays))),
      'linkedRecordCount': preview.linkedCount,
      'linkedCountComplete': preview.linkedCountComplete,
    });
    batch.delete(sourceRef);
    await batch.commit();
    final saved = await trashRef.get();
    if (!saved.exists || (await sourceRef.get()).exists) throw StateError('Trash move दोबारा पढ़कर सत्यापित नहीं हुआ।');
    await IntelligentDiaryService.instance.record(
      action: 'Record moved to Trash',
      how: 'Manual Setting → Trash → atomic Firestore archive',
      why: '${preview.collection}/${preview.id} को reversible तरीके से हटाना',
      result: 'रिकॉर्ड Trash में सुरक्षित है; 30 दिन बाद expiresAt TTL से purge होगा।',
      status: 'success',
      safeDetails: {'sourceCollection': preview.collection, 'sourceId': preview.id, 'linkedRecordCount': preview.linkedCount, 'linkedCountComplete': preview.linkedCountComplete},
    );
    return trashId;
  }

  Future<String> archiveLocalDraft(AdminDraft draft) async {
    await _requireAdmin();
    final trashId = 'localAdminDrafts__${draft.id}';
    final trashRef = _db.collection('adminTrash').doc(trashId);
    final existingTrash = await trashRef.get();
    if (existingTrash.exists) {
      final data = existingTrash.data()!;
      if (data['sourceCollection'] != 'localAdminDrafts' || data['sourceId'] != draft.id) {
        throw StateError('इस Draft ID के लिए अलग cloud Trash रिकॉर्ड मौजूद है; उसे overwrite नहीं किया।');
      }
      return trashId;
    }
    final user = _auth.currentUser!;
    await trashRef.set({
      'trashId': trashId,
      'sourceCollection': 'localAdminDrafts',
      'sourceId': draft.id,
      'snapshot': draft.toJson(),
      'deletedBy': user.uid,
      'deletedAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(DateTime.now().toUtc().add(const Duration(days: retentionDays))),
      'linkedRecordCount': 0,
      'linkedCountComplete': true,
    });
    final check = await trashRef.get();
    if (!check.exists) throw StateError('Draft का cloud Trash backup सत्यापित नहीं हुआ।');
    return trashId;
  }

  Future<void> restore(String trashId) async {
    await _requireAdmin();
    final trashRef = _db.collection('adminTrash').doc(trashId);
    final snapshot = await trashRef.get();
    final data = snapshot.data();
    if (data == null) throw StateError('Trash रिकॉर्ड नहीं मिला या 30 दिन बाद साफ हो चुका है।');
    final expires = data['expiresAt'];
    if (expires is! Timestamp || !expires.toDate().isAfter(DateTime.now())) throw StateError('Restore की 30 दिन की अवधि समाप्त हो चुकी है।');
    final collection = (data['sourceCollection'] ?? '').toString();
    final id = (data['sourceId'] ?? '').toString();
    if ((!_allowedCollections.contains(collection) && collection != 'localAdminDrafts') || id.isEmpty || data['snapshot'] is! Map) throw StateError('Trash record का source सुरक्षित allowlist में नहीं है।');
    if (collection == 'localAdminDrafts') {
      await AdminDraftStore.instance.restoreSnapshot(Map<String, dynamic>.from(data['snapshot'] as Map));
      await trashRef.delete();
      await IntelligentDiaryService.instance.record(
        action: 'Local Draft restored from cloud Trash',
        how: 'Manual Setting → Trash → local Draft recovery',
        why: 'Draft ID $id को वापस लाना',
        result: 'Draft मूल ID पर स्थानीय Draft Box में Restore हुआ।',
        status: 'success',
        safeDetails: {'sourceCollection': collection, 'sourceId': id},
      );
      return;
    }
    final sourceRef = _db.collection(collection).doc(id);
    if ((await sourceRef.get()).exists) throw StateError('उसी ID का रिकॉर्ड पहले से मौजूद है; overwrite नहीं किया गया।');
    final restored = Map<String, dynamic>.from(data['snapshot'] as Map);
    if (collection == 'serviceMatchProposals') {
      restored['proposalStatus'] = 'pending_admin_review';
      restored['createdAt'] = FieldValue.serverTimestamp();
      restored['restoredFromTrash'] = true;
    }
    if (collection == 'products') {
      restored['createdAt'] = FieldValue.serverTimestamp();
      restored['updatedAt'] = FieldValue.serverTimestamp();
      restored['restoredFromTrash'] = true;
    }
    final batch = _db.batch();
    batch.set(sourceRef, restored);
    batch.delete(trashRef);
    await batch.commit();
    if (!(await sourceRef.get()).exists || (await trashRef.get()).exists) throw StateError('Restore दोबारा पढ़कर सत्यापित नहीं हुआ।');
    await IntelligentDiaryService.instance.record(
      action: 'Record restored from Trash',
      how: 'Manual Setting → Trash → restore to original collection and ID',
      why: '$collection/$id को वापस लाना',
      result: 'मूल ID पर रिकॉर्ड वापस आया।',
      status: 'success',
      safeDetails: {'sourceCollection': collection, 'sourceId': id},
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchTrash() =>
      _db.collection('adminTrash').orderBy('deletedAt', descending: true).snapshots();
}
