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
      'discountPercent': row['discountPercent'] ?? 0,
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
    final price = payload.containsKey('price') ? (payload['price'] as num?)?.toDouble() : (current['price'] as num?)?.toDouble();
    final discount = payload.containsKey('discountPercent') ? (payload['discountPercent'] as num?)?.toInt() : (current['discountPercent'] as num?)?.toInt() ?? 0;
    final available = payload['available'] is bool ? payload['available'] as bool : current['available'] == true;
    final name = (payload['name'] ?? current['name'] ?? '').toString().trim();
    final description = (payload['description'] ?? current['description'] ?? '').toString().trim();
    final categoryId = (payload['categoryId'] ?? current['categoryId'] ?? '').toString().trim();
    if (price == null || !price.isFinite || price <= 0 || discount < 0 || discount > 100 ||
        name.isEmpty || categoryId.isEmpty) {
      throw ArgumentError('कीमत/छूट/उत्पाद विवरण अमान्य है। कोई बदलाव लागू नहीं हुआ।');
    }
    await ProductCloudStore.instance.updateProduct(
      id: id,
      name: name,
      description: description,
      categoryId: categoryId,
      price: price,
      available: available,
      imageUrl: (current['imageUrl'] ?? '').toString(),
      discountPercent: discount,
    );
    final verified = await ProductCloudStore.instance.getProductsForAdmin();
    final updated = verified.where((p) => p['id'] == id).toList();
    if (updated.length != 1 ||
        (updated.single['price'] as num?)?.toDouble() != price ||
        updated.single['available'] != available ||
        ((updated.single['discountPercent'] as num?)?.toInt() ?? 0) != discount ||
        updated.single['name'] != name ||
        updated.single['categoryId'] != categoryId) {
      throw StateError('डेटा लिखने के बाद सत्यापन मेल नहीं खाया। बदलाव सफल घोषित नहीं किया गया।');
    }
    return ['उत्पाद $id: कीमत/उपलब्धता/छूट/विवरण Firestore में लिखे और दोबारा पढ़कर सत्यापित किए गए'];
  }
}
