import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';

class AdminMenuManagerScreen extends StatefulWidget {
  const AdminMenuManagerScreen({super.key});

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
    final key = GlobalKey<FormState>();
    String cat = old?.categoryId ?? 'breakfast';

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
                    decoration: const InputDecoration(labelText: 'प्रोडक्ट का नाम'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'नाम जरूरी है'
                        : null,
                  ),
                  TextFormField(
                    controller: desc,
                    maxLength: 180,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'विवरण (वैकल्पिक)'),
                  ),
                  TextFormField(
                    controller: imageUrl,
                    onChanged: (_) => refresh(() {}),
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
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
                  if (imageUrl.text.trim().isNotEmpty)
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
                            errorBuilder: (_, __, ___) => const Center(
                              child: Text('फोटो लोड नहीं हुई — लिंक जाँचें'),
                            ),
                          ),
                        ),
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    value: cat,
                    decoration: const InputDecoration(labelText: 'कैटेगरी'),
                    items: cats.entries
                        .map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ))
                        .toList(),
                    onChanged: (v) => refresh(() => cat = v ?? cat),
                  ),
                  TextFormField(
                    controller: price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'कीमत (₹)'),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      return n == null || n <= 0 ? 'सही कीमत डालें' : null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dc, false),
              child: const Text('रद्द करें'),
            ),
            ElevatedButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(dc, true);
              },
              child: const Text('क्लाउड में सेव करें'),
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
  }

  Future<void> _archive(MenuItem item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('प्रोडक्ट छिपाएँ?'),
        content: Text(
          '“${item.name}” ग्राहकों को उपलब्ध नहीं दिखेगा। रिकॉर्ड और यूनिक आईडी सुरक्षित रहेंगे।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('रद्द करें'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('छिपाएँ'),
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
      appBar: AppBar(title: const Text('OWNER PRODUCT MANAGER')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('प्रोडक्ट जोड़ें'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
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
                              style: const TextStyle(color: Colors.deepOrange),
                            ),
                          const SizedBox(height: 12),
                          const Text(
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
                            style: const TextStyle(color: Colors.deepOrange),
                          ),
                        ),
                      ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'कुल प्रोडक्ट: ${items.length} · उपलब्ध: ${items.where((e) => e.available).length}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.forest,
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
                                    child: item.imageUrl.trim().isEmpty
                                        ? const Icon(Icons.restaurant_rounded,
                                            color: AppTheme.forest)
                                        : Image.network(
                                            item.imageUrl,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(Icons.broken_image_outlined,
                                                    color: AppTheme.muted),
                                          ),
                                  ),
                                ),
                                title: Text(
                                  item.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  '${cats[item.categoryId] ?? item.categoryId} · ₹${item.price.toStringAsFixed(2)}\nID: ${item.id}${item.description.isEmpty ? '' : '\n${item.description}'}',
                                ),
                                isThreeLine: true,
                                trailing: PopupMenuButton<String>(
                                  onSelected: (v) {
                                    if (v == 'edit') _edit(item);
                                    if (v == 'hide') _archive(item);
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('बदलें'),
                                    ),
                                    if (item.available)
                                      const PopupMenuItem(
                                        value: 'hide',
                                        child: Text('ग्राहकों से छिपाएँ'),
                                      ),
                                  ],
                                ),
                              ),
                              SwitchListTile(
                                dense: true,
                                title: const Text('ग्राहकों को उपलब्ध दिखाएँ'),
                                value: item.available,
                                activeColor: AppTheme.emerald,
                                onChanged: (v) async {
                                  try {
                                    await MenuItemStore.instance.update(
                                      item.copyWith(available: v),
                                    );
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
