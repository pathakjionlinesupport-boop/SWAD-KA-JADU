import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product_cloud_store.dart';

/// Executes only narrowly allow-listed, reversible catalogue updates.
/// Payment, booking confirmation, contact disclosure, matching and security
/// are deliberately outside this service.
class AdminDraftActionService {
  AdminDraftActionService._();
  static final instance = AdminDraftActionService._();

  Future<List<Map<String, dynamic>>> readCatalogueForAdmin() async {
    final rows = await ProductCloudStore.instance.getProductsForAdmin();
    return rows.map((row) => {
      'id': row['id'],
      'name': row['name'],
      'categoryId': row['categoryId'],
      'price': row['price'],
      'available': row['available'],
    }).toList(growable: false);
  }

  Future<List<String>> apply(Map<String, dynamic> payload) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('सत्यापित Admin सत्र नहीं मिला। कोई बदलाव लागू नहीं हुआ।');
    }
    final type = payload['type'];
    if (type != 'update_product') {
      throw StateError('यह Action अभी सुरक्षित सूची में उपलब्ध नहीं है। कोई बदलाव लागू नहीं हुआ।');
    }
    final id = (payload['productId'] ?? '').toString().trim();
    if (!id.startsWith('SKJ-PRD-')) {
      throw ArgumentError('उत्पाद की सत्यापित यूनिक ID नहीं मिली। कोई बदलाव लागू नहीं हुआ।');
    }
    final products = await ProductCloudStore.instance.getProductsForAdmin();
    final matches = products.where((p) => p['id'] == id).toList();
    if (matches.length != 1) {
      throw StateError('यह उत्पाद ID मौजूदा कैटलॉग में एक बार नहीं मिली। कोई बदलाव लागू नहीं हुआ।');
    }
    final current = matches.single;
    const mutableFields = ['price', 'available', 'name', 'description', 'categoryId'];
    final changes = <String, dynamic>{};
    for (final field in mutableFields) {
      if (!payload.containsKey(field)) continue;
      final value = payload[field];
      if (field == 'price') {
        if (value is! num || !value.isFinite || value <= 0 || value > 1000000) {
          throw ArgumentError('कीमत अमान्य है। कोई बदलाव लागू नहीं हुआ।');
        }
        changes[field] = value.toDouble();
      } else if (field == 'available') {
        if (value is! bool) throw ArgumentError('उपलब्धता का मान अमान्य है।');
        changes[field] = value;
      } else {
        if (value is! String || value.trim().isEmpty || value.length > (field == 'description' ? 500 : 150)) {
          throw ArgumentError('उत्पाद का $field विवरण अमान्य है।');
        }
        changes[field] = value.trim();
      }
    }
    if (changes.isEmpty) {
      throw ArgumentError('इस प्रस्ताव में कोई अनुमत उत्पाद बदलाव नहीं है।');
    }
    changes['updatedAt'] = FieldValue.serverTimestamp();
    await FirebaseFirestore.instance.collection('products').doc(id).update(changes);
    final verified = await ProductCloudStore.instance.getProductsForAdmin();
    final updated = verified.where((p) => p['id'] == id).toList();
    if (updated.length != 1 || changes.entries.any((entry) =>
        entry.key != 'updatedAt' && updated.single[entry.key] != entry.value)) {
      throw StateError('डेटा लिखने के बाद सत्यापन मेल नहीं खाया। बदलाव सफल घोषित नहीं किया गया।');
    }
    return ['उत्पाद $id: कीमत/उपलब्धता/नाम/विवरण/कैटेगरी Firestore में लिखे और दोबारा पढ़कर सत्यापित किए गए'];
  }
}
