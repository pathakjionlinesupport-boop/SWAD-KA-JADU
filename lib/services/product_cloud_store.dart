import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'record_id_service.dart';

/// Firestore-backed product records. This repository is deliberately separate
/// from MenuItemStore until the legacy local catalogue can be migrated safely.
class ProductCloudStore {
  ProductCloudStore._();

  static final instance = ProductCloudStore._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('products');

  Future<String> addProduct({
    required String name,
    required String description,
    required String categoryId,
    required double price,
    bool available = true,
  }) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('उत्पाद जोड़ने के लिए सत्यापित एडमिन लॉगिन जरूरी है।');
    }
    if (name.trim().isEmpty || categoryId.trim().isEmpty || price <= 0) {
      throw ArgumentError('उत्पाद का नाम, कैटेगरी और सही कीमत जरूरी है।');
    }

    // ID allocation is centralized and collision-safe. If the subsequent
    // document write fails, a sequence number may be skipped but never reused.
    final id = await RecordIdService.instance.nextId(RecordIdType.product);
    final now = FieldValue.serverTimestamp();
    await _products.doc(id).set({
      'id': id,
      'name': name.trim(),
      'description': description.trim(),
      'categoryId': categoryId.trim(),
      'price': price,
      'available': available,
      'createdAt': now,
      'updatedAt': now,
      'createdBy': user.uid,
    });
    return id;
  }

  Future<void> updateProduct({
    required String id,
    required String name,
    required String description,
    required String categoryId,
    required double price,
    required bool available,
  }) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('उत्पाद बदलने के लिए सत्यापित एडमिन लॉगिन जरूरी है।');
    }
    if (!id.startsWith('SKJ-PRD-') ||
        name.trim().isEmpty ||
        categoryId.trim().isEmpty ||
        price <= 0) {
      throw ArgumentError('उत्पाद का विवरण या यूनिक आईडी अमान्य है।');
    }
    await _products.doc(id).update({
      'name': name.trim(),
      'description': description.trim(),
      'categoryId': categoryId.trim(),
      'price': price,
      'available': available,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setAvailability(String id, bool available) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified || !id.startsWith('SKJ-PRD-')) {
      throw StateError('उत्पाद बदलने के लिए सत्यापित एडमिन लॉगिन जरूरी है।');
    }
    await _products.doc(id).update({
      'available': available,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> watchAvailableProducts() {
    return _products
        .where('available', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Map<String, dynamic>.from(doc.data()))
            .toList(growable: false));
  }
}
