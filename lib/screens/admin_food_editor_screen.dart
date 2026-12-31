import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/menu_item_store.dart';
import '../services/product_cloud_store.dart';
import '../services/product_category_catalog_service.dart';
import '../services/firestore_trash_service.dart';
import '../services/trash_action_coordinator.dart';
import '../widgets/product_image.dart';

IconData _categoryIconData(int codePoint) {
  const available = <IconData>[
    Icons.breakfast_dining_rounded,
    Icons.rice_bowl_rounded,
    Icons.local_pizza_rounded,
    Icons.ramen_dining_rounded,
    Icons.soup_kitchen_rounded,
    Icons.fastfood_rounded,
    Icons.tapas_rounded,
    Icons.lunch_dining_rounded,
  ];
  return available.firstWhere(
    (icon) => icon.codePoint == codePoint,
    orElse: () => Icons.fastfood_rounded,
  );
}
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/menu_item_store.dart';
import '../services/product_cloud_store.dart';
import '../services/product_category_catalog_service.dart';
import '../services/firestore_trash_service.dart';
import '../services/trash_action_coordinator.dart';
import '../widgets/product_image.dart';

class AdminFoodEditorScreen extends StatefulWidget {
  const AdminFoodEditorScreen({super.key});
  @override
  State<AdminFoodEditorScreen> createState() => _AdminFoodEditorScreenState();
}

class _AdminFoodEditorScreenState extends State<AdminFoodEditorScreen> {
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      await ProductCategoryCatalogService.instance.ensureDefaults();
      await MenuItemStore.instance.loadForAdmin();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('खाना कैटलॉग नहीं खुला: $e')));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _editProduct({MenuItem? item, required List<ProductCategory> categories}) async {
    final result = await showDialog<_ProductEditorResult>(
      context: context,
      builder: (_) => _ProductEditorDialog(item: item, categories: categories),
    );
    if (result == null) return;
    try {
      if (item == null) {
        await ProductCloudStore.instance.addProduct(
          name: result.name, description: result.description, categoryId: result.categoryId,
          price: result.price, available: result.available, discountPercent: result.discountPercent,
          imageUrl: result.imageUrl,
        );
      } else {
        await ProductCloudStore.instance.updateProduct(
          id: item.id, name: result.name, description: result.description, categoryId: result.categoryId,
          price: result.price, available: result.available, discountPercent: result.discountPercent,
          imageUrl: result.imageUrl,
        );
      }
      await MenuItemStore.instance.loadForAdmin();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product सेव और सत्यापित हुआ।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Product सेव नहीं हुआ: $e')));
    }
  }

  Future<void> _addCategory() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('नई Food Category'),
      content: TextField(controller: controller, maxLength: 80, decoration: const InputDecoration(labelText: 'Category नाम')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('जोड़ें')),
      ],
    ));
    controller.dispose();
    if (name == null || name.isEmpty) return;
    try {
      await ProductCategoryCatalogService.instance.add(name);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नई Category जुड़ गई।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Category नहीं जुड़ी: $e')));
    }
  }

  Future<void> _renameCategory(ProductCategory category) async {
    final controller = TextEditingController(text: category.name);
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Category का नाम बदलें'),
      content: TextField(controller: controller, maxLength: 80),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('सेव')),
      ],
    ));
    controller.dispose();
    if (name == null || name.isEmpty) return;
    try {
      await ProductCategoryCatalogService.instance.save(ProductCategory(
        id: category.id, name: name, iconCodePoint: category.iconCodePoint,
        sortOrder: category.sortOrder, enabled: category.enabled,
      ));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('नाम नहीं बदला: $e'))); }
  }

  Future<void> _chooseCategoryIcon(ProductCategory category) async {
    const icons = <IconData>[
      Icons.breakfast_dining_rounded, Icons.rice_bowl_rounded,
      Icons.local_pizza_rounded, Icons.ramen_dining_rounded,
      Icons.soup_kitchen_rounded, Icons.fastfood_rounded,
      Icons.tapas_rounded, Icons.lunch_dining_rounded,
    ];
    final selected = await showDialog<int>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Category आइकॉन चुनें'),
      content: Wrap(spacing: 10, runSpacing: 10, children: [
        for (final icon in icons)
          IconButton.filledTonal(onPressed: () => Navigator.pop(ctx, icon.codePoint), icon: Icon(icon)),
      ]),
    ));
    if (selected == null) return;
    try {
      await ProductCategoryCatalogService.instance.save(ProductCategory(
        id: category.id, name: category.name, iconCodePoint: selected,
        sortOrder: category.sortOrder, enabled: category.enabled,
      ));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Category आइकॉन नहीं बदला: $e'))); }
  }

  Future<void> _deleteCategory(ProductCategory category) async {
    try {
      final preview = await FirestoreTrashService.instance.preview('productCategories', category.id);
      if (preview.linkedCount > 0) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('इस Category में ${preview.linkedCount} Products हैं। पहले Products को दूसरी Category में ले जाएँ।')));
        return;
      }
      await TrashActionCoordinator.move(context: context, collection: 'productCategories', id: category.id, displayName: category.name);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Category Trash में नहीं गई: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('खाना Editor'),
        bottom: const TabBar(tabs: [Tab(text: 'कैटेगरी'), Tab(text: 'Products')]),
      ),
      body: _loading ? const Center(child: CircularProgressIndicator()) : TabBarView(children: [
        _categories(),
        _products(),
      ]),
    ),
  );

  Widget _categories() => StreamBuilder<List<ProductCategory>>(
    stream: ProductCategoryCatalogService.instance.watchCategories(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text('Category सूची नहीं मिली: ${snapshot.error}'));
      final categories = snapshot.data ?? ProductCategoryCatalogService.defaults;
      return ListView(padding: const EdgeInsets.all(12), children: [
        for (final category in categories)
          Card(child: ListTile(
            leading: Icon(_categoryIconData(category.iconCodePoint)),
            title: Text(category.name, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(category.id),
            trailing: Wrap(spacing: 0, crossAxisAlignment: WrapCrossAlignment.center, children: [
              IconButton(tooltip: 'आइकॉन बदलें', onPressed: () => _chooseCategoryIcon(category), icon: const Icon(Icons.palette_outlined)),
              Switch(value: category.enabled, onChanged: (v) async {
                try { await ProductCategoryCatalogService.instance.setEnabled(category, v); }
                catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिति नहीं बदली: $e'))); }
              }),
              PopupMenuButton<String>(
                onSelected: (choice) {
                  if (choice == 'rename') _renameCategory(category);
                  if (choice == 'delete') _deleteCategory(category);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('नाम बदलें')),
                  PopupMenuItem(value: 'delete', child: Text('कूड़ादान में भेजें')),
                ],
              ),
            ]),
          )),
        const SizedBox(height: 8),
        FilledButton.icon(onPressed: _addCategory, icon: const Icon(Icons.add), label: const Text('नई Category जोड़ें')),
      ]);
    },
  );

  Widget _products() => StreamBuilder<List<ProductCategory>>(
    stream: ProductCategoryCatalogService.instance.watchCategories(),
    builder: (context, categorySnapshot) {
      final categories = categorySnapshot.data ?? ProductCategoryCatalogService.defaults;
      return ValueListenableBuilder<List<MenuItem>>(
        valueListenable: MenuItemStore.instance.items,
        builder: (context, items, _) => Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 4), child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(onPressed: () => _editProduct(categories: categories), icon: const Icon(Icons.add), label: const Text('नया Product जोड़ें')),
          )),
          Expanded(child: items.isEmpty
            ? const Center(child: Text('अभी कोई Cloud Product नहीं मिला।'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final matchedCategories = categories.where((c) => c.id == item.categoryId).toList();
                  final categoryName = matchedCategories.isEmpty ? item.categoryId : matchedCategories.first.name;
                  return Card(child: ListTile(
                    leading: SizedBox(width: 52, height: 52, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: productImage(item.imageUrl))),
                    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('$categoryName · INR ${item.price.toStringAsFixed(2)} · ${item.discountPercent}% छूट\nID: ${item.id}'),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (choice) async {
                        if (choice == 'edit') await _editProduct(item: item, categories: categories);
                        if (choice == 'toggle') {
                          await MenuItemStore.instance.setAvailability(item.id, !item.available);
                          await MenuItemStore.instance.loadForAdmin();
                        }
                        if (choice == 'delete') {
                          final moved = await TrashActionCoordinator.move(context: context, collection: 'products', id: item.id, displayName: item.name);
                          if (moved) await MenuItemStore.instance.loadForAdmin();
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('बदलें')),
                        PopupMenuItem(value: 'toggle', child: Text(item.available ? 'बंद करें' : 'चालू करें')),
                        const PopupMenuItem(value: 'delete', child: Text('कूड़ादान में भेजें')),
                      ],
                    ),
                  ));
                },
              )),
        ]),
      );
    },
  );
}

class _ProductEditorResult {
  const _ProductEditorResult({required this.name, required this.description, required this.categoryId, required this.price, required this.discountPercent, required this.available, required this.imageUrl});
  final String name, description, categoryId, imageUrl;
  final double price;
  final int discountPercent;
  final bool available;
}

class _ProductEditorDialog extends StatefulWidget {
  const _ProductEditorDialog({this.item, required this.categories});
  final MenuItem? item;
  final List<ProductCategory> categories;
  @override
  State<_ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<_ProductEditorDialog> {
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _description = TextEditingController(text: widget.item?.description ?? '');
  late final _price = TextEditingController(text: widget.item?.price.toString() ?? '');
  late final _discount = TextEditingController(text: widget.item?.discountPercent.toString() ?? '0');
  late String _category = widget.item?.categoryId ?? widget.categories.first.id;
  late String _imageUrl = widget.item?.imageUrl ?? '';
  late bool _available = widget.item?.available ?? true;
  bool _busy = false;

  @override
  void dispose() { _name.dispose(); _description.dispose(); _price.dispose(); _discount.dispose(); super.dispose(); }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 48, maxWidth: 900, maxHeight: 900);
    if (picked == null) return;
    final bytes = await File(picked.path).readAsBytes();
    if (bytes.isEmpty || bytes.length > 600000) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('फोटो 600 KB से छोटी रखें; दोबारा कम resolution में चुनें।')));
      return;
    }
    setState(() => _imageUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}');
  }

  void _save() {
    final price = double.tryParse(_price.text.trim());
    final discount = int.tryParse(_discount.text.trim());
    if (_name.text.trim().isEmpty || price == null || price <= 0 || discount == null || discount < 0 || discount > 100) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नाम, सही INR कीमत और 0–100% छूट भरें।')));
      return;
    }
    Navigator.pop(context, _ProductEditorResult(
      name: _name.text.trim(), description: _description.text.trim(), categoryId: _category,
      price: price, discountPercent: discount, available: _available, imageUrl: _imageUrl,
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.item == null ? 'नया Product' : 'Product बदलें'),
    content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: _name, maxLength: 100, decoration: const InputDecoration(labelText: 'Product नाम')),
      TextField(controller: _description, maxLength: 500, maxLines: 2, decoration: const InputDecoration(labelText: 'विवरण')),
      DropdownButtonFormField<String>(
        value: _category,
        decoration: const InputDecoration(labelText: 'Category'),
        items: widget.categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
        onChanged: (v) => setState(() => _category = v ?? _category),
      ),
      TextField(controller: _price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Base कीमत (INR)')),
      TextField(controller: _discount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'छूट प्रतिशत (0–100)')),
      SwitchListTile(title: const Text('Product चालू रखें'), value: _available, onChanged: (v) => setState(() => _available = v)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Text(_imageUrl.isEmpty ? 'Product फोटो नहीं चुनी' : 'Product फोटो चुनी गई')),
        TextButton.icon(onPressed: _pickPhoto, icon: const Icon(Icons.photo_library_outlined), label: const Text('फोटो चुनें')),
      ]),
      if (_imageUrl.isNotEmpty) SizedBox(height: 120, child: productImage(_imageUrl)),
      const Padding(padding: EdgeInsets.only(top: 8), child: Text('फोटो Firestore Product record में compressed JPEG के रूप में रखी जाएगी।', style: TextStyle(fontSize: 11))),
    ]))),
    actions: [
      TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('रद्द')),
      FilledButton(onPressed: _busy ? null : _save, child: const Text('सेव')),
    ],
  );
}
