import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/product_image.dart';
import '../services/catalogue_defaults.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';

class AdminMenuManagerScreen extends StatefulWidget {
  AdminMenuManagerScreen({super.key});

  @override
  State<AdminMenuManagerScreen> createState() => _AdminMenuManagerScreenState();
}

class _AdminMenuManagerScreenState extends State<AdminMenuManagerScreen> {
  bool loading = true;
  static const cats = {
    'breakfast': 'इंडियन नाश्ता',
    'indian': 'इंडियन फूड',
    'fast_food': 'फास्ट फूड',
    'chinese': 'चाइनीज',
    'south_indian': 'साउथ इंडियन',
    'snacks': 'स्नैक्स',
    'chaat_street_food': 'चाट एवं स्ट्रीट फूड',
    'paratha_kulcha': 'पराठा एवं कुलचा',
    'tea': 'चाय',
    'sweets': 'मिठाई',
    'rice': 'चावल एवं बिरयानी',
    'beverages': 'पेय पदार्थ',
    'thali': 'थाली एवं संपूर्ण भोजन',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await MenuItemStore.instance.loadForAdmin();
    } catch (error) {
      _message('क्लाउड मेन्यू नहीं खुला: $error');
    }
    if (mounted) setState(() => loading = false);
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _edit([MenuItem? old]) async {
    final name = TextEditingController(text: old?.name ?? '');
    final desc = TextEditingController(text: old?.description ?? '');
    final price = TextEditingController(
      text: old?.price.toStringAsFixed(2) ?? '',
    );
    final imageUrl = TextEditingController(text: old?.imageUrl ?? '');
    final discount = TextEditingController(text: '${old?.discountPercent ?? 0}');
    final key = GlobalKey<FormState>();
    String cat = old?.categoryId ?? 'breakfast';
    bool picking = false;
    int previewDiscount = old?.discountPercent ?? 0;
    Future<void> pickPhoto(StateSetter refresh) async {
      if (picking) return;
      refresh(() => picking = true);
      try {
        final file = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 640, maxHeight: 640, imageQuality: 65,
        );
        if (file == null) return;
        final bytes = await file.readAsBytes();
        if (bytes.length > 450000) {
          _message('फोटो बड़ी है। कृपया छोटी फोटो चुनें।');
          return;
        }
        imageUrl.text = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      } catch (e) {
        _message('फोटो नहीं चुनी जा सकी: $e');
      } finally {
        if (mounted) refresh(() => picking = false);
      }
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(old == null ? 'नया प्रोडक्ट जोड़ें' : 'प्रोडक्ट बदलें'),
          content: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    maxLength: 60,
                    decoration: InputDecoration(labelText: 'प्रोडक्ट का नाम'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'नाम जरूरी है'
                        : null,
                  ),
                  TextFormField(
                    controller: desc,
                    maxLength: 180,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: 'विवरण (वैकल्पिक)'),
                  ),
                  if (imageUrl.text.startsWith('data:image/jpeg;base64,'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SizedBox(height: 120, child: productImage(imageUrl.text)),
                    ),
                  OutlinedButton.icon(
                    onPressed: picking ? null : () => pickPhoto(refresh),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('गैलरी से फोटो चुनें'),
                  ),
                  if (imageUrl.text.startsWith('data:image/jpeg;base64,'))
                    TextButton(onPressed: () => refresh(() => imageUrl.clear()),
                      child: const Text('फोटो हटाएँ')),
                  if (!imageUrl.text.startsWith('data:image/jpeg;base64,'))
                  TextFormField(
                    controller: imageUrl,
                    onChanged: (_) => refresh(() {}),
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: 'प्रोडक्ट फोटो का HTTPS लिंक (वैकल्पिक)',
                      hintText: 'https://...'
                    ),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (value.isEmpty) return null;
                      final uri = Uri.tryParse(value);
                      return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
                          ? null : 'फोटो का सही HTTPS लिंक डालें';
                    },
                  ),
                  if (imageUrl.text.trim().isNotEmpty &&
                      !imageUrl.text.startsWith('data:image/jpeg;base64,'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 120,
                          width: double.infinity,
                          color: Colors.white,
                          child: Image.network(
                            imageUrl.text.trim(),
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Center(
                              child: Text('फोटो लोड नहीं हुई — लिंक जाँचें'),
                            ),
                          ),
                        ),
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    value: cat,
                    decoration: InputDecoration(labelText: 'कैटेगरी'),
                    items: cats.entries
                        .map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ))
                        .toList(),
                    onChanged: (v) => refresh(() => cat = v ?? cat),
                  ),
                  DropdownButtonFormField<int>(
                    value: previewDiscount,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'डिस्काउंट (%)',
                      helperText: 'चुनने पर नई कीमत नीचे दिखेगी',
                    ),
                    items: [
                      for (final percent in List<int>.generate(101, (i) => i))
                        DropdownMenuItem(value: percent, child: Text('$percent%')),
                    ],
                    onChanged: (value) {
                      if (value != null) refresh(() {
                        previewDiscount = value;
                        discount.text = '$value';
                      });
                    },
                  ),
                  TextFormField(
                    controller: price,
                    onChanged: (_) => refresh(() {}),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'कीमत (₹)'),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      return n == null || !n.isFinite || n <= 0 ? 'सही कीमत डालें' : null;
                    },
                  ),
                  Builder(builder: (_) {
                    final original = double.tryParse(price.text);
                    final valid = original != null && original.isFinite && original > 0;
                    final sale = valid ? original * (100 - previewDiscount) / 100 : null;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('ऑफर का पूर्वावलोकन', style: TextStyle(fontWeight: FontWeight.bold)),
                            Text('छूट: $previewDiscount%'),
                            Text(sale == null ? 'पहले सही कीमत डालें' : 'नई कीमत: ₹${sale.toStringAsFixed(2)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                            if (sale != null) Text('बचत: ₹${((original ?? 0) - sale).toStringAsFixed(2)}'),
                            const Text('सेव करने पर यह ऑफर ग्राहकों को दिखेगा।'),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dc, false),
              child: Text('रद्द करें'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!picking && key.currentState!.validate()) Navigator.pop(dc, true);
              },
              child: Text('क्लाउड में सेव करें'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final item = MenuItem(
          id: old?.id ?? '',
          name: name.text.trim(),
          description: desc.text.trim(),
          categoryId: cat,
          price: double.parse(price.text),
          discountPercent: int.parse(discount.text),
          available: old?.available ?? true,
          imageUrl: imageUrl.text.trim(),
        );
        if (old == null) {
          await MenuItemStore.instance.add(item);
        } else {
          await MenuItemStore.instance.update(item);
        }
        _message('प्रोडक्ट क्लाउड में सेव हो गया।');
      } catch (error) {
        _message('सेव नहीं हुआ: $error');
      }
    }

    name.dispose();
    desc.dispose();
    price.dispose();
    imageUrl.dispose();
    discount.dispose();
  }

  Future<void> _deleteProduct(MenuItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('प्रोडक्ट सूची से हटाएँ?'),
        content: Text('“${item.name}” ग्राहकों की सूची से हटेगा। रिकॉर्ड सुरक्षित रहेगा और एडमिन इसे फिर उपलब्ध कर सकते हैं।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('रद्द करें')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('डिलीट करें')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await MenuItemStore.instance.delete(item.id);
      _message('प्रोडक्ट ग्राहकों की सूची से हट गया। रिकॉर्ड सुरक्षित है।');
    } catch (error) {
      _message('प्रोडक्ट डिलीट नहीं हुआ: $error');
    }
  }

  Future<void> _archive(MenuItem item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('प्रोडक्ट छिपाएँ?'),
        content: Text(
          '“${item.name}” ग्राहकों को उपलब्ध नहीं दिखेगा। रिकॉर्ड और यूनिक आईडी सुरक्षित रहेंगे।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('रद्द करें'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('छिपाएँ'),
          ),
        ],
      ),
    );
    if (yes == true) {
      try {
        await MenuItemStore.instance.delete(item.id);
        _message('प्रोडक्ट सुरक्षित रखते हुए छिपा दिया गया।');
      } catch (error) {
        _message('बदलाव नहीं हुआ: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('OWNER PRODUCT MANAGER')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: Icon(Icons.add),
        label: Text('प्रोडक्ट जोड़ें'),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator())
          : ValueListenableBuilder<List<MenuItem>>(
              valueListenable: MenuItemStore.instance.items,
              builder: (context, items, _) {
                final error = MenuItemStore.instance.cloudError;
                if (error != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'क्लाउड मेन्यू लोड नहीं हुआ। इंटरनेट और एडमिन लॉगिन जाँचें।\n$error',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (MenuItemStore.instance.migrationWarning != null)
                            Text(
                              MenuItemStore.instance.migrationWarning!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.deepOrange),
                            ),
                          SizedBox(height: 12),
                          Text(
                            'अभी क्लाउड में कोई प्रोडक्ट नहीं है।\n“प्रोडक्ट जोड़ें” दबाकर अपने असली प्रोडक्ट जोड़ें।',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  children: [
                    if (MenuItemStore.instance.migrationWarning != null)
                      Card(
                        color: Colors.orange.withOpacity(.12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            MenuItemStore.instance.migrationWarning!,
                            style: TextStyle(color: Colors.deepOrange),
                          ),
                        ),
                      ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'कुल प्रोडक्ट: ${items.length} · उपलब्ध: ${items.where((e) => e.available).length}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.adaptiveTextColor(AppTheme.forest),
                          ),
                        ),
                      ),
                    ),
                    ...items.map((item) => Card(
                          child: Column(
                            children: [
                              ListTile(
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: Container(
                                    width: 54,
                                    height: 54,
                                    color: Colors.white,
                                    child: item.imageUrl.trim().isNotEmpty
                                        ? productImage(item.imageUrl,
                                            fallback: Icon(Icons.broken_image_outlined,
                                                color: AppTheme.adaptiveTextColor(AppTheme.muted)))
                                        : catalogueDishAsset(item.name) != null
                                            ? Image.asset(catalogueDishAsset(item.name)!,
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) => Icon(Icons.restaurant_rounded, color: AppTheme.forest))
                                            : Icon(Icons.restaurant_rounded, color: AppTheme.forest),
                                  ),
                                ),
                                title: Text(
                                  item.name,
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  '${cats[item.categoryId] ?? item.categoryId} · ₹${item.price.toStringAsFixed(2)} · ${item.discountPercent}% छूट · ₹${item.salePrice.toStringAsFixed(2)}\nID: ${item.id}${item.description.isEmpty ? '' : '\n${item.description}'}',
                                ),
                                isThreeLine: true,
                                trailing: PopupMenuButton<String>(
                                  onSelected: (v) {
                                    if (v == 'edit') _edit(item);
                                    if (v == 'hide') _archive(item);
                                    if (v == 'delete') _deleteProduct(item);
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('बदलें'),
                                    ),
                                    if (item.available)
                                      PopupMenuItem(
                                        value: 'hide',
                                        child: Text('ग्राहकों से छिपाएँ'),
                                      ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('ग्राहकों की सूची से हटाएँ'),
                                    ),
                                  ],
                                ),
                              ),
                              SwitchListTile(
                                dense: true,
                                title: Text('ग्राहकों को उपलब्ध दिखाएँ'),
                                value: item.available,
                                activeColor: AppTheme.emerald,
                                onChanged: (v) async {
                                  try {
                                    await MenuItemStore.instance.setAvailability(item.id, v);
                                  } catch (error) {
                                    _message('बदलाव नहीं हुआ: $error');
                                  }
                                },
                              ),
                            ],
                          ),
                        )),
                  ],
                );
              },
            ),
    );
  }
}
