import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'product_cloud_store.dart';
import 'catalogue_defaults.dart';

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.price,
    this.available = true,
    this.imageUrl = '',
    this.discountPercent = 0,
  });

  final String id;
  final String name;
  final String description;
  final String categoryId;
  final double price;
  final bool available;
  final String imageUrl;
  final int discountPercent;
  double get salePrice => (price * (100 - discountPercent) / 100 * 100).round() / 100;

  MenuItem copyWith({
    String? name,
    String? description,
    String? categoryId,
    double? price,
    bool? available,
    String? imageUrl,
    int? discountPercent,
  }) => MenuItem(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    categoryId: categoryId ?? this.categoryId,
    price: price ?? this.price,
    available: available ?? this.available,
    imageUrl: imageUrl ?? this.imageUrl,
    discountPercent: discountPercent ?? this.discountPercent,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'price': price,
    'available': available,
    'imageUrl': imageUrl,
    'discountPercent': discountPercent,
  };

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    categoryId: json['categoryId'] as String,
    price: (json['price'] as num).toDouble(),
    available: json['available'] as bool? ?? true,
    imageUrl: json['imageUrl'] as String? ?? '',
    discountPercent: ((json['discountPercent'] as num?)?.toInt() ?? 0).clamp(0, 100).toInt(),
  );

  factory MenuItem.fromCloud(Map<String, dynamic> data) => MenuItem(
    id: data['id'] as String,
    name: data['name'] as String,
    description: data['description'] as String? ?? '',
    categoryId: data['categoryId'] as String,
    price: (data['price'] as num).toDouble(),
    available: data['available'] as bool? ?? true,
    imageUrl: data['imageUrl'] as String? ?? '',
    discountPercent: ((data['discountPercent'] as num?)?.toInt() ?? 0).clamp(0, 100).toInt(),
  );
}

class MenuItemStore {
  MenuItemStore._();
  static final instance = MenuItemStore._();
  static const _storage = FlutterSecureStorage();
  static const _key = 'swad_owner_menu_items_v1';

  final items = ValueNotifier<List<MenuItem>>([]);
  StreamSubscription<List<Map<String, dynamic>>>? _cloudSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _categorySubscription;
  List<Map<String, dynamic>> _customerCloudRecords = [];
  Set<String> _visibleCategoryIds = {'breakfast','indian','fast_food','chinese','south_indian','snacks','chaat_street_food','paratha_kulcha'};

  void _publishCustomerItems() {
    items.value = _customerCloudRecords
        .where((row) => _visibleCategoryIds.contains((row['categoryId'] ?? '').toString()))
        .map(MenuItem.fromCloud).toList(growable: false);
  }
  bool _localLoaded = false;
  String? cloudError;
  String? migrationWarning;
  bool isCategoryVisible(String categoryId) => _visibleCategoryIds.contains(categoryId);

  static const List<MenuItem> _starterMenu = [
    MenuItem(id: 'starter_breakfast_01', name: 'आलू पराठा', description: 'दही और अचार के साथ गरमागरम पराठा', categoryId: 'breakfast', price: 60),
    MenuItem(id: 'starter_breakfast_02', name: 'पोहा', description: 'मूंगफली और ताज़ी हरी धनिया वाला पोहा', categoryId: 'breakfast', price: 40),
    MenuItem(id: 'starter_indian_01', name: 'पनीर बटर मसाला', description: 'मलाईदार टमाटर ग्रेवी में पनीर', categoryId: 'indian', price: 150),
    MenuItem(id: 'starter_indian_02', name: 'दाल तड़का', description: 'देसी घी और मसालों का तड़का', categoryId: 'indian', price: 110),
    MenuItem(id: 'starter_fast_01', name: 'वेज बर्गर', description: 'सब्ज़ियों की टिक्की और ताज़ी सलाद', categoryId: 'fast_food', price: 80),
    MenuItem(id: 'starter_fast_02', name: 'वेज पिज़्ज़ा', description: 'सब्ज़ियों और चीज़ से सजा पिज़्ज़ा', categoryId: 'fast_food', price: 140),
    MenuItem(id: 'starter_chinese_01', name: 'वेज नूडल्स', description: 'ताज़ी सब्ज़ियों के साथ हक्का नूडल्स', categoryId: 'chinese', price: 100),
    MenuItem(id: 'starter_chinese_02', name: 'वेज फ्राइड राइस', description: 'सब्ज़ियों वाला चाइनीज़ फ्राइड राइस', categoryId: 'chinese', price: 110),
    MenuItem(id: 'starter_south_01', name: 'मसाला डोसा', description: 'सांभर और नारियल चटनी के साथ', categoryId: 'south_indian', price: 90),
    MenuItem(id: 'starter_south_02', name: 'इडली सांभर', description: 'नरम इडली, सांभर और चटनी', categoryId: 'south_indian', price: 70),
    MenuItem(id: 'starter_snacks_01', name: 'समोसा', description: 'मसालेदार आलू की भरावन वाला कुरकुरा समोसा', categoryId: 'snacks', price: 20),
    MenuItem(id: 'starter_snacks_02', name: 'जलेबी', description: 'गरमागरम चाशनी वाली जलेबी', categoryId: 'snacks', price: 50),
  ];

  Future<void> _loadLocalPreservingData() async {
    if (_localLoaded) return;
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null || raw.trim().isEmpty) {
        items.value = List<MenuItem>.from(_starterMenu);
        await _saveLocal();
      } else {
        final saved = (jsonDecode(raw) as List<dynamic>)
            .map((entry) => MenuItem.fromJson(entry as Map<String, dynamic>))
            .toList();
        final merged = List<MenuItem>.from(saved);
        if (merged.isEmpty) merged.addAll(_starterMenu);
        for (final categoryId in const [
          'breakfast', 'indian', 'fast_food',
          'chinese', 'south_indian', 'snacks',
        ]) {
          final count = merged.where((item) => item.categoryId == categoryId).length;
          if (count < 2) {
            merged.addAll(_starterMenu.where((item) =>
              item.categoryId == categoryId &&
              !merged.any((savedItem) => savedItem.id == item.id)
            ).take(2 - count));
          }
        }
        items.value = merged;
        if (merged.length != saved.length) await _saveLocal();
      }
    } catch (_) {
      // Keep the original local catalogue intact if storage parsing fails.
      try {
        final raw = await _storage.read(key: _key);
        if (raw != null && raw.trim().isNotEmpty) {
          items.value = (jsonDecode(raw) as List<dynamic>)
              .map((entry) => MenuItem.fromJson(entry as Map<String, dynamic>))
              .toList();
        } else {
          items.value = List<MenuItem>.from(_starterMenu);
        }
      } catch (_) {
        items.value = List<MenuItem>.from(_starterMenu);
      }
    }
    _localLoaded = true;
  }

  Future<void> _saveLocal() async {
    await _storage.write(
      key: _key,
      value: jsonEncode(items.value.map((item) => item.toJson()).toList()),
    );
  }

  /// Customer catalogue: only products currently available in Firestore.
  Future<void> load() async {
    await _cloudSubscription?.cancel();
    await _categorySubscription?.cancel();
    cloudError = null;
    items.value = [];
    _customerCloudRecords = [];
    if (Firebase.apps.isEmpty) return;
    _categorySubscription = FirebaseFirestore.instance.doc('categorySettings/current').snapshots().listen(
      (snapshot) {
        final raw = snapshot.data()?['visibleCategoryIds'];
        if (raw is List) {
          final parsed = raw.whereType<String>().toSet();
          if (parsed.isNotEmpty) _visibleCategoryIds = parsed.intersection({
            'breakfast','indian','fast_food','chinese','south_indian','snacks','chaat_street_food','paratha_kulcha',
          });
        }
        _publishCustomerItems();
      },
      onError: (Object error) => debugPrint('Category visibility settings unavailable: $error'),
    );
    _cloudSubscription = ProductCloudStore.instance.watchProducts(availableOnly: true).listen(
      (records) {
        cloudError = null;
        _customerCloudRecords = records;
        _publishCustomerItems();
      },
      onError: (Object error) {
        cloudError = error.toString();
        _customerCloudRecords = [];
        items.value = [];
      },
    );
  }

  /// Admin catalogue: watches cloud products without automatically importing
  /// old local records. Local data is preserved.
  Future<void> loadForAdmin() async {
    // Do not re-import local records on every visit: a deleted cloud product
    // must not be recreated from a legacy copy. Local data remains untouched.
    cloudError = null;
    migrationWarning = null;
    // Do not automatically recreate products removed by the owner.
    await _cloudSubscription?.cancel();
    await _categorySubscription?.cancel();
    _customerCloudRecords = [];
    items.value = [];
    _cloudSubscription = ProductCloudStore.instance.watchProducts(availableOnly: false).listen(
      (records) {
        cloudError = null;
        items.value = records.map(MenuItem.fromCloud).toList(growable: false);
      },
      onError: (Object error) {
        cloudError = error.toString();
        items.value = [];
      },
    );
  }

  Future<void> _ensureDefaultCatalogue() async {
    final existing = await ProductCloudStore.instance.getProductsForAdmin();
    final usedNames = existing.map((e) => (e['name'] as String? ?? '').trim().toLowerCase()).toSet();
    final counts = <String, int>{};
    for (final record in existing) {
      final category = record['categoryId'] as String? ?? '';
      counts[category] = (counts[category] ?? 0) + 1;
    }
    for (final category in const ['breakfast','indian','fast_food','chinese','south_indian','snacks','chaat_street_food','paratha_kulcha']) {
      var remaining = 5 - (counts[category] ?? 0);
      if (remaining <= 0) continue;
      for (final dish in catalogueDefaults.where((d) => d.categoryId == category)) {
        if (remaining <= 0) break;
        if (usedNames.contains(dish.name.toLowerCase())) continue;
        await ProductCloudStore.instance.importLegacyProduct(
          legacyId: 'catalogue_v1_${dish.id}', name: dish.name,
          description: dish.description, categoryId: dish.categoryId,
          price: dish.price, available: true,
        );
        usedNames.add(dish.name.toLowerCase());
        remaining--;
      }
    }
  }

  Future<void> add(MenuItem item) async {
    await ProductCloudStore.instance.addProduct(
      name: item.name,
      description: item.description,
      categoryId: item.categoryId,
      price: item.price,
      available: item.available,
      imageUrl: item.imageUrl,
      discountPercent: item.discountPercent,
    );
  }

  Future<void> update(MenuItem item) async {
    await ProductCloudStore.instance.updateProduct(
      id: item.id,
      name: item.name,
      description: item.description,
      categoryId: item.categoryId,
      price: item.price,
      available: item.available,
      imageUrl: item.imageUrl,
      discountPercent: item.discountPercent,
    );
  }

  /// Change visibility without rewriting the product details or discount.
  Future<void> setAvailability(String id, bool available) async {
    await ProductCloudStore.instance.setAvailability(id, available);
  }

  Future<void> deletePermanently(String id, {required String pin}) async {
    await ProductCloudStore.instance.deleteProduct(id, pin: pin);
  }

  /// Products are archived by making them unavailable; records are never deleted.
  Future<void> delete(String id) async {
    await ProductCloudStore.instance.setAvailability(id, false);
  }
}
