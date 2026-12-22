import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'record_id_service.dart';

/// Firestore is the authoritative catalogue for both admin and customer views.
class ProductCloudStore {
  ProductCloudStore._();

  static final instance = ProductCloudStore._();

  // Resolve Firebase lazily so UI-only widget tests can construct the store
  // before Firebase is initialized. Production app initializes Firebase first.
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('products');

  Future<String> addProduct({
    required String name,
    required String description,
    required String categoryId,
    required double price,
    bool available = true,
    String? legacyId,
    String imageUrl = '',
    int discountPercent = 0,
  }) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('उत्पाद जोड़ने के लिए सत्यापित एडमिन लॉगिन जरूरी है।');
    }
    if (discountPercent < 0 || discountPercent > 99) throw ArgumentError('डिस्काउंट 0 से 99 प्रतिशत तक रखें।');
    if (name.trim().isEmpty || categoryId.trim().isEmpty || !price.isFinite || price <= 0) {
      throw ArgumentError('उत्पाद का नाम, कैटेगरी और सही कीमत जरूरी है।');
    }

    if (discountPercent != 0) {
      throw StateError('इस समय बिना डिस्काउंट के प्रोडक्ट जोड़ें। डिस्काउंट सेव करना उपलब्ध नहीं है।');
    }

    // A legacy lookup makes retries safe if the previous upload reached
    // Firestore but the device lost its response before recording completion.
    if (legacyId != null && legacyId.trim().isNotEmpty) {
      final existing = await _products
          .where('legacyId', isEqualTo: legacyId.trim())
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        return existing.docs.first.id;
      }
    }

    final id = await RecordIdService.instance.nextId(RecordIdType.product);
    final now = FieldValue.serverTimestamp();
    final data = <String, dynamic>{
      'id': id,
      'name': name.trim(),
      'description': description.trim(),
      'categoryId': categoryId.trim(),
      'price': price,
      'available': available,
      if (imageUrl.trim().isNotEmpty) 'imageUrl': imageUrl.trim(),
      'createdAt': now,
      'updatedAt': now,
      'createdBy': user.uid,
    };
    if (legacyId != null && legacyId.trim().isNotEmpty) {
      data['legacyId'] = legacyId.trim();
    }
    await _products.doc(id).set(data);
    return id;
  }

  Future<String> importLegacyProduct({
    required String legacyId,
    required String name,
    required String description,
    required String categoryId,
    required double price,
    required bool available,
    String imageUrl = '',
    int discountPercent = 0,
  }) {
    return addProduct(
      legacyId: legacyId,
      name: name,
      description: description,
      categoryId: categoryId,
      price: price,
      available: available,
      imageUrl: imageUrl,
      discountPercent: discountPercent,
    );
  }

  Future<void> updateProduct({
    required String id,
    required String name,
    required String description,
    required String categoryId,
    required double price,
    required bool available,
    String imageUrl = '',
    int discountPercent = 0,
  }) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('उत्पाद बदलने के लिए सत्यापित एडमिन लॉगिन जरूरी है।');
    }
    if (discountPercent < 0 || discountPercent > 99) throw ArgumentError('डिस्काउंट 0 से 99 प्रतिशत तक रखें।');
    if (!id.startsWith('SKJ-PRD-') ||
        name.trim().isEmpty ||
        categoryId.trim().isEmpty ||
        !price.isFinite || price <= 0) {
      throw ArgumentError('उत्पाद का विवरण या यूनिक आईडी अमान्य है।');
    }
    final existing = await _products.doc(id).get();
    final previousDiscount = (existing.data()?['discountPercent'] as num?)?.toInt() ?? 0;
    if (discountPercent != previousDiscount) {
      throw StateError('इस समय डिस्काउंट बदलना उपलब्ध नहीं है।');
    }
    await _products.doc(id).update({
      'name': name.trim(),
      'description': description.trim(),
      'categoryId': categoryId.trim(),
      'price': price,
      'available': available,
      'imageUrl': imageUrl.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProduct(String id) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified || !id.startsWith('SKJ-PRD-')) {
      throw StateError('प्रोडक्ट डिलीट करने के लिए सत्यापित एडमिन लॉगिन जरूरी है।');
    }
    await _products.doc(id).delete();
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

  Future<List<Map<String, dynamic>>> getProductsForAdmin() async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) throw StateError('सत्यापित एडमिन लॉगिन जरूरी है।');
    final snapshot = await _products.get();
    return snapshot.docs.map((doc) => Map<String, dynamic>.from(doc.data())).toList(growable: false);
  }

  Stream<List<Map<String, dynamic>>> watchProducts({
    required bool availableOnly,
  }) {
    // Widget tests that only exercise customer navigation have no Firebase app.
    // Return an empty catalogue there; real app sessions use Firestore below.
    if (Firebase.apps.isEmpty) {
      return Stream<List<Map<String, dynamic>>>.value(
        const <Map<String, dynamic>>[],
      );
    }
    Query<Map<String, dynamic>> query = _products;
    if (availableOnly) {
      query = query.where('available', isEqualTo: true);
    }
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => Map<String, dynamic>.from(doc.data()))
        .toList(growable: false));
  }
}
