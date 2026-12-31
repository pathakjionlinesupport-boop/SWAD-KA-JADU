import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProductCategory {
  const ProductCategory({required this.id, required this.name, required this.iconCodePoint, required this.sortOrder, this.enabled = true});
  final String id, name;
  final int iconCodePoint, sortOrder;
  final bool enabled;
  Map<String, dynamic> toMap() => {
    'id': id, 'name': name, 'iconCodePoint': iconCodePoint,
    'sortOrder': sortOrder, 'enabled': enabled,
    'updatedAt': FieldValue.serverTimestamp(),
  };
  factory ProductCategory.fromMap(Map<String, dynamic> data) => ProductCategory(
    id: (data['id'] ?? '').toString(), name: (data['name'] ?? '').toString(),
    iconCodePoint: data['iconCodePoint'] is int ? data['iconCodePoint'] as int : 0xe56c,
    sortOrder: data['sortOrder'] is int ? data['sortOrder'] as int : 999,
    enabled: data['enabled'] != false,
  );
}

class ProductCategoryCatalogService {
  ProductCategoryCatalogService._();
  static final instance = ProductCategoryCatalogService._();
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  static const defaults = <ProductCategory>[
    ProductCategory(id: 'breakfast', name: 'नाश्ता', iconCodePoint: 0xe56c, sortOrder: 1),
    ProductCategory(id: 'indian', name: 'भारतीय खाना', iconCodePoint: 0xe532, sortOrder: 2),
    ProductCategory(id: 'fast_food', name: 'फास्ट फूड', iconCodePoint: 0xe56c, sortOrder: 3),
    ProductCategory(id: 'chinese', name: 'चाइनीज', iconCodePoint: 0xe56c, sortOrder: 4),
    ProductCategory(id: 'south_indian', name: 'साउथ इंडियन', iconCodePoint: 0xe56c, sortOrder: 5),
    ProductCategory(id: 'snacks', name: 'स्नैक्स', iconCodePoint: 0xe56c, sortOrder: 6),
    ProductCategory(id: 'chaat_street_food', name: 'चाट / स्ट्रीट फूड', iconCodePoint: 0xe56c, sortOrder: 7),
    ProductCategory(id: 'paratha_kulcha', name: 'पराठा / कुलचा', iconCodePoint: 0xe56c, sortOrder: 8),
  ];

  Future<void> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null || user.emailVerified != true) throw StateError('सत्यापित Admin लॉगिन जरूरी है।');
  }

  Future<void> ensureDefaults() async {
    await _requireAdmin();
    final batch = _db.batch();
    for (final category in defaults) {
      final ref = _db.collection('productCategories').doc(category.id);
      final snapshot = await ref.get();
      if (!snapshot.exists) batch.set(ref, category.toMap());
    }
    await batch.commit();
  }

  Stream<List<ProductCategory>> watchCategories({bool enabledOnly = false}) =>
    _db.collection('productCategories').snapshots().map((snapshot) {
      final stored = {for (final doc in snapshot.docs) doc.id: doc.data()};
      final categories = defaults.map((fallback) {
        final data = stored[fallback.id];
        if (data == null) return fallback;
        return ProductCategory(
          id: fallback.id,
          name: data['name'] is String && (data['name'] as String).isNotEmpty ? data['name'] as String : fallback.name,
          iconCodePoint: data['iconCodePoint'] is int ? data['iconCodePoint'] as int : fallback.iconCodePoint,
          sortOrder: data['sortOrder'] is int ? data['sortOrder'] as int : fallback.sortOrder,
          enabled: data['enabled'] is bool ? data['enabled'] as bool : fallback.enabled,
        );
      }).toList();
      for (final doc in snapshot.docs.where((d) => !defaults.any((item) => item.id == d.id))) {
        categories.add(ProductCategory.fromMap(doc.data()));
      }
      final filtered = enabledOnly ? categories.where((c) => c.enabled).toList() : categories;
      filtered.sort((a,b) => a.sortOrder.compareTo(b.sortOrder));
      return filtered;
    });

  Future<void> _syncVisibility(String id, bool enabled) async {
    final ref = _db.doc('categorySettings/current');
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      final raw = snapshot.data()?['visibleCategoryIds'];
      final visible = raw is List ? raw.whereType<String>().toSet() : defaults.map((c) => c.id).toSet();
      if (enabled) {
        visible.add(id);
      } else {
        visible.remove(id);
        if (visible.isEmpty) throw StateError('कम-से-कम एक Food category ग्राहक को दिखनी चाहिए।');
      }
      tx.set(ref, {'visibleCategoryIds': visible.toList(), 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    });
  }

  Future<ProductCategory> getCategory(String id) async {
    final fallback = defaults.where((c) => c.id == id).toList();
    final doc = await _db.collection('productCategories').doc(id).get();
    if (!doc.exists && fallback.isEmpty) throw StateError('Category ID नहीं मिली।');
    final data = doc.data();
    if (data == null) return fallback.single;
    return ProductCategory.fromMap(data);
  }

  Future<void> save(ProductCategory category) async {
    await _requireAdmin();
    if (category.id.trim().isEmpty || category.name.trim().isEmpty || category.name.length > 80) throw ArgumentError('Category का ID या नाम गलत है।');
    await _db.collection('productCategories').doc(category.id).set(category.toMap(), SetOptions(merge: true));
    await _syncVisibility(category.id, category.enabled);
    final check = await _db.collection('productCategories').doc(category.id).get();
    if (check.data()?['name'] != category.name || check.data()?['enabled'] != category.enabled) throw StateError('Category बदलाव सत्यापित नहीं हुआ।');
  }

  Future<void> setEnabled(ProductCategory category, bool enabled) async {
    await save(ProductCategory(id: category.id, name: category.name, iconCodePoint: category.iconCodePoint, sortOrder: category.sortOrder, enabled: enabled));
  }

  Future<void> add(String name) async {
    await _requireAdmin();
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 80) throw ArgumentError('Category का नाम 1 से 80 अक्षर रखें।');
    final id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    final current = await _db.collection('productCategories').get();
    await save(ProductCategory(id: id, name: clean, iconCodePoint: 0xe56c, sortOrder: current.docs.length + 1));
  }
}
