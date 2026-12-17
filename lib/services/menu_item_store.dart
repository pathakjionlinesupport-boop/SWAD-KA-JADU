import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.price,
    this.available = true,
  });

  final String id;
  final String name;
  final String description;
  final String categoryId;
  final double price;
  final bool available;

  MenuItem copyWith({
    String? name,
    String? description,
    String? categoryId,
    double? price,
    bool? available,
  }) => MenuItem(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    categoryId: categoryId ?? this.categoryId,
    price: price ?? this.price,
    available: available ?? this.available,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'price': price,
    'available': available,
  };

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    categoryId: json['categoryId'] as String,
    price: (json['price'] as num).toDouble(),
    available: json['available'] as bool? ?? true,
  );
}

class MenuItemStore {
  MenuItemStore._();
  static final instance = MenuItemStore._();
  static const _storage = FlutterSecureStorage();
  static const _key = 'swad_owner_menu_items_v1';

  final items = ValueNotifier<List<MenuItem>>([]);
  bool _loaded = false;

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

  Future<void> load() async {
    if (_loaded) return;
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null || raw.trim().isEmpty) {
        items.value = List<MenuItem>.from(_starterMenu);
        await _save();
      } else {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final saved = decoded
            .map((entry) => MenuItem.fromJson(entry as Map<String, dynamic>))
            .toList();
        if (saved.isEmpty) {
          items.value = List<MenuItem>.from(_starterMenu);
          await _save();
        } else {
          // Preserve existing owner-entered dishes and fill only categories
          // that have fewer than two items. Never overwrite custom entries.
          final merged = List<MenuItem>.from(saved);
          for (final categoryId in const [
            'breakfast', 'indian', 'fast_food',
            'chinese', 'south_indian', 'snacks',
          ]) {
            final existingCount = merged.where((item) => item.categoryId == categoryId).length;
            final missingCount = 2 - existingCount;
            if (missingCount > 0) {
              final additions = _starterMenu
                  .where((item) => item.categoryId == categoryId &&
                      !merged.any((savedItem) => savedItem.id == item.id))
                  .take(missingCount);
              merged.addAll(additions);
            }
          }
          items.value = merged;
          if (merged.length != saved.length) await _save();
        }
      }
    } catch (_) {
      items.value = List<MenuItem>.from(_starterMenu);
      await _save();
    }
    _loaded = true;
  }

  Future<void> _save() async {
    await _storage.write(
      key: _key,
      value: jsonEncode(items.value.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> add(MenuItem item) async {
    items.value = [...items.value, item];
    await _save();
  }

  Future<void> update(MenuItem item) async {
    items.value = items.value.map((entry) => entry.id == item.id ? item : entry).toList();
    await _save();
  }

  Future<void> delete(String id) async {
    items.value = items.value.where((entry) => entry.id != id).toList();
    await _save();
  }
}
