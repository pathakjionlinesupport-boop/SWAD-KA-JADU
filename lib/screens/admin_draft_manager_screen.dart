import 'dart:io';
import 'package:flutter/material.dart';
import '../services/admin_draft_store.dart';
import '../services/ai_command_orchestrator.dart';
import '../theme/app_theme.dart';

class AdminDraftManagerScreen extends StatefulWidget {
  const AdminDraftManagerScreen({super.key});
  @override
  State<AdminDraftManagerScreen> createState() => _AdminDraftManagerScreenState();
}

class _AdminDraftManagerScreenState extends State<AdminDraftManagerScreen> {
  List<AdminDraft> _drafts = [];
  bool _loading = true;
  final Set<String> _busyDraftIds = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await AdminDraftStore.instance.load();
    if (!mounted) return;
    setState(() { _drafts = items; _loading = false; });
  }

  Future<void> _create([AdminDraft? existing]) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final details = TextEditingController(text: existing?.details ?? '');
    final cost = TextEditingController(text: existing?.cost ?? '0');
    final key = GlobalKey<FormState>();
    String category = existing?.category ?? 'ऐप सामग्री';
    String costType = existing?.costType ?? 'मुफ्त';
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('नया प्रस्ताव / Draft'),
          content: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(controller: title, maxLength: 70, decoration: const InputDecoration(labelText: 'प्रस्ताव का नाम'), validator: (v) => v == null || v.trim().isEmpty ? 'नाम जरूरी है' : null),
                TextFormField(controller: details, maxLines: 3, decoration: const InputDecoration(labelText: 'क्या बदलना / जोड़ना है?'), validator: (v) => v == null || v.trim().isEmpty ? 'विवरण जरूरी है' : null),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'विभाग'),
                  items: const ['ऐप सामग्री', 'डिजाइन', 'फीचर', 'AI सेवा', 'अन्य'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => refresh(() => category = v ?? category),
                ),
                DropdownButtonFormField<String>(
                  value: costType,
                  decoration: const InputDecoration(labelText: 'लागत का प्रकार'),
                  items: const ['मुफ्त', 'एक बार भुगतान', 'मासिक भुगतान'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => refresh(() => costType = v ?? costType),
                ),
                TextFormField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'अनुमानित लागत (₹)', helperText: 'मुफ्त होने पर 0 रखें'), validator: (v) => double.tryParse(v ?? '') == null || double.parse(v!) < 0 ? 'सही लागत डालें' : null),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
            ElevatedButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(dialogContext, true); }, child: const Text('Draft सेव करें')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final updated = AdminDraft(
        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.text.trim(),
        details: details.text.trim(),
        category: category,
        cost: double.parse(cost.text.trim()).toStringAsFixed(2),
        costType: costType,
        createdAt: existing?.createdAt ?? DateTime.now(),
        status: existing?.status ?? 'pending',
        imagePath: existing?.imagePath,
      );
      if (existing == null) {
        await AdminDraftStore.instance.add(updated);
      } else {
        await AdminDraftStore.instance.update(updated);
      }
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(existing == null ? 'प्रस्ताव सेव हो गया। अभी कोई बदलाव लाइव नहीं हुआ।' : 'Draft अपडेट हुआ। अभी कोई बदलाव लाइव नहीं हुआ।')));
    }
    title.dispose(); details.dispose(); cost.dispose();
  }

  Future<void> _approve(AdminDraft draft) async {
    if (_busyDraftIds.contains(draft.id)) return;
    final ok = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('प्रस्ताव लागू करें?'),
      content: Text('“${draft.title}” को Accept करके Gemini से सुरक्षित स्थानीय बदलाव लागू करवाएँ? केवल मौजूदा मेन्यू नाम/विवरण या कैटेगरी दृश्यता जैसे सीमित बदलाव संभव हैं। डिजाइन, नई स्क्रीन या कोड बदलाव इस बटन से सीधे लागू नहीं होंगे।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('वापस')),
        ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Accept और लागू करें')),
      ],
    ));
    if (ok != true || !mounted) return;
    setState(() => _busyDraftIds.add(draft.id));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gemini सुरक्षित बदलाव लागू करने की कोशिश कर रहा है…')));
    try {
      final result = await AiCommandOrchestrator.instance.applyApprovedDraft(draft);
      if (!mounted) return;
      if (result.success) {
        await AdminDraftStore.instance.update(draft.copyWith(status: 'applied'));
        await _load();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('बदलाव लागू और सत्यापित हुआ: ${result.appliedActions.join(', ')}')));
      } else {
        await _load();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message), duration: const Duration(seconds: 7)));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('कार्रवाई विफल: $error')));
    } finally {
      if (mounted) setState(() => _busyDraftIds.remove(draft.id));
    }
  }

  Future<void> _alternative(AdminDraft draft) async {
    if (_busyDraftIds.contains(draft.id)) return;
    setState(() => _busyDraftIds.add(draft.id));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('एक बिल्कुल नया विकल्प तैयार हो रहा है…')));
    try {
      final result = await AiCommandOrchestrator.instance.createAlternative(draft);
      if (!mounted) return;
      if (result.success) await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.success ? 'नया स्वतंत्र विकल्प Draft Manager में सेव हुआ।' : 'विकल्प नहीं बन सका: ${result.error ?? 'अज्ञात त्रुटि'}')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('विकल्प बनाने में त्रुटि: $error')));
    } finally {
      if (mounted) setState(() => _busyDraftIds.remove(draft.id));
    }
  }

  Future<void> _reject(AdminDraft draft) async {
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('प्रस्ताव अस्वीकार करें?'),
      content: Text('“${draft.title}” को अस्वीकार करके इतिहास में सुरक्षित रखना चाहते हैं? रिकॉर्ड हटाया नहीं जाएगा।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('रद्द करें')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('अस्वीकार करें')),
      ],
    ));
    if (ok == true && mounted) {
      setState(() => _busyDraftIds.add(draft.id));
      try {
        await AdminDraftStore.instance.delete(draft.id);
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draft रद्द करके हटा दिया गया।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Draft हट नहीं सका: $error')));
      } finally {
        if (mounted) setState(() => _busyDraftIds.remove(draft.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _drafts.where((d) => d.status == 'pending').length;
    final applied = _drafts.where((d) => d.status == 'applied').length;
    return Scaffold(
      appBar: AppBar(title: const Text('DRAFT BOX · इतिहास')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('नया Draft')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
        onRefresh: _load,
        child: _drafts.isEmpty
          ? ListView(padding: const EdgeInsets.all(24), children: const [
              SizedBox(height: 90),
              Icon(Icons.drafts_outlined, size: 58, color: AppTheme.muted),
              SizedBox(height: 14),
              Text('अभी कोई प्रस्ताव या इतिहास नहीं है।', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('ऑनलाइन और ऑफलाइन दोनों के अलग-अलग ड्राफ्ट तथा उनका पूरा इतिहास यहीं दिखाई देगा।', textAlign: TextAlign.center),
            ])
          : ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, AppTheme.emerald]),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.gold.withOpacity(.75)),
                  boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.14), blurRadius: 14, offset: const Offset(0, 5))],
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _count('कुल रिकॉर्ड', _drafts.length, AppTheme.gold),
                  _count('लंबित', pending, const Color(0xFFFFD98A)),
                  _count('लागू', applied, const Color(0xFFB8F0C8)),
                ]),
              ),
              ..._drafts.map(_card),
            ]),
      ),
    );
  }

  Widget _count(String label, int value, Color color) => Column(children: [
    Text('$value', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: color)),
    Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
  ]);

  Widget _card(AdminDraft draft) {
    final busy = _busyDraftIds.contains(draft.id);
    return Card(
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: AppTheme.gold.withOpacity(.55))),
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(draft.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
            Chip(
              label: Text(draft.status == 'applied' ? 'लागू' : (draft.status == 'approved' ? 'मंजूर' : (draft.status == 'rejected' ? 'अस्वीकृत' : (draft.status == 'selected' ? 'AI ने चुना' : 'लंबित')))),
              backgroundColor: (draft.status == 'applied' || draft.status == 'approved') ? Colors.green.shade100 : (draft.status == 'rejected' ? Colors.red.shade100 : (draft.status == 'selected' ? Colors.blue.shade100 : AppTheme.gold.withOpacity(0.18))),
            ),
          ]),
          const SizedBox(height: 6),
          if (draft.agentName != null) ...[
            Text('तैयारकर्ता: ${draft.agentName}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.emerald)),
            const SizedBox(height: 6),
          ],
          if (draft.imagePath != null && draft.imagePath!.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(draft.imagePath!),
                width: double.infinity,
                height: 300,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('पोस्टर की तस्वीर इस समय नहीं खुल सकी।'),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(draft.details),
          const Divider(height: 22),
          Text('विभाग: ${draft.category}'),
          Text('लागत: ${draft.costType} · ₹${draft.cost}'),
          Text('तारीख: ${draft.createdAt.toLocal().toString().substring(0, 16)}', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ElevatedButton.icon(
                onPressed: busy || draft.status == 'applied' || draft.status == 'rejected' ? null : () => _approve(draft),
                icon: const Icon(Icons.check_circle_outline),
                label: Text(busy ? 'प्रतीक्षा…' : (draft.status == 'applied' ? 'लागू हो चुका' : 'Accept')),
              ),
              OutlinedButton.icon(
                onPressed: busy || draft.status == 'rejected' || draft.status == 'applied' ? null : () => _reject(draft),
                icon: const Icon(Icons.delete_outline),
                label: Text(draft.status == 'rejected' ? 'इतिहास में सुरक्षित' : 'Reject'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _alternative(draft),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('दूसरा विकल्प'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  }
}