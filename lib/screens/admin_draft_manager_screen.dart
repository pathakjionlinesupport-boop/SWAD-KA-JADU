import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'package:flutter/services.dart';
import '../services/admin_draft_store.dart';
import '../services/ai_command_orchestrator.dart';
import '../theme/app_theme.dart';
import 'admin_gemini_matching_screen.dart';

class AdminDraftManagerScreen extends StatefulWidget {
  AdminDraftManagerScreen({super.key});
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

  Future<void> _openMatchingDrafts() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AdminGeminiMatchingScreen()));
    if (mounted) setState(() {});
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
          title: Text('नया प्रस्ताव / Draft'),
          content: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(controller: title, maxLength: 70, decoration: InputDecoration(labelText: 'प्रस्ताव का नाम'), validator: (v) => v == null || v.trim().isEmpty ? 'नाम जरूरी है' : null),
                TextFormField(controller: details, maxLines: 5, decoration: InputDecoration(labelText: 'क्या, क्यों और Accept करने पर क्या होगा?', helperText: 'आसान हिंदी में लिखें: क्या बनाया, क्यों जरूरी, Accept से क्या होगा, जोखिम और वापस करने का तरीका।'), validator: (v) => v == null || v.trim().isEmpty ? 'विवरण जरूरी है' : null),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: InputDecoration(labelText: 'विभाग'),
                  items: ['ऐप सामग्री', 'डिजाइन', 'फीचर', 'AI सेवा', 'अन्य'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => refresh(() => category = v ?? category),
                ),
                DropdownButtonFormField<String>(
                  value: costType,
                  decoration: InputDecoration(labelText: 'लागत का प्रकार'),
                  items: ['मुफ्त', 'एक बार भुगतान', 'मासिक भुगतान'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => refresh(() => costType = v ?? costType),
                ),
                TextFormField(controller: cost, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'अनुमानित लागत (₹)', helperText: 'मुफ्त होने पर 0 रखें'), validator: (v) => double.tryParse(v ?? '') == null || double.parse(v!) < 0 ? 'सही लागत डालें' : null),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text('रद्द करें')),
            ElevatedButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(dialogContext, true); }, child: Text('Draft सेव करें')),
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
        actionPayload: existing?.actionPayload,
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
      title: Text('प्रस्ताव लागू करें?'),
      content: Text('“${draft.title}” को Admin की मंज़ूरी दें? मंज़ूरी के बाद ऐप केवल उपलब्ध और सत्यापित action ही चला सकता है। यदि इस काम का action मौजूद नहीं है, तो कोई लाइव बदलाव नहीं होगा और कारण साफ दिखेगा। डिजाइन, नई स्क्रीन या कोड बदलाव इस बटन से सीधे लागू नहीं होंगे।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text('वापस')),
        ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text('Accept / मंज़ूरी दें')),
      ],
    ));
    if (ok != true || !mounted) return;
    setState(() => _busyDraftIds.add(draft.id));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('मंज़ूरी के बाद उपलब्ध action की जाँच हो रही है…')));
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message), duration: Duration(seconds: 7)));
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('एक बिल्कुल नया विकल्प तैयार हो रहा है…')));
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
    if (mounted) {
      setState(() => _busyDraftIds.add(draft.id));
      try {
        await AdminDraftStore.instance.delete(draft.id);
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Draft रद्द करके हटा दिया गया।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Draft हट नहीं सका: $error')));
      } finally {
        if (mounted) setState(() => _busyDraftIds.remove(draft.id));
      }
    }
  }

  Future<void> _acceptGovernmentDraft(QueryDocumentSnapshot<Map<String, dynamic>> draft) async {
    final data = draft.data();
    final deadline = data['deadline'] is Timestamp ? (data['deadline'] as Timestamp).toDate() : null;
    await FirebaseFirestore.instance.collection('governmentSchemes').doc(draft.id).set({
      ...data, 'status': 'approved', 'approvedAt': FieldValue.serverTimestamp(),
      'deleteAfter': deadline == null ? null : Timestamp.fromDate(deadline.add(const Duration(days: 7))),
    });
    await draft.reference.delete();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draft मंजूर करके ग्राहक वाली स्कीम में भेजा गया।')));
  }

  Future<void> _rejectGovernmentDraft(QueryDocumentSnapshot<Map<String, dynamic>> draft) async {
    await draft.reference.delete();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draft हटाया गया।')));
  }

  Future<void> _alternativeGovernmentDraft(QueryDocumentSnapshot<Map<String, dynamic>> draft) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Admin सत्यापन उपलब्ध नहीं।')));
      return;
    }
    await FirebaseFirestore.instance.collection('governmentSchemeRequests').add({
      'requestedBy': user.uid, 'status': 'queued', 'createdAt': FieldValue.serverTimestamp(),
      'scope': ['central', 'punjab'], 'domains': ['pib.gov.in', 'india.gov.in', 'upsc.gov.in', 'ibps.in'],
      'alternativeFor': draft.id,
    });
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('दूसरा विकल्प माँगा गया है। Worker इसे queue से उठाएगा।')));
  }

  Widget _governmentDrafts() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('governmentSchemeDrafts').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Padding(padding: const EdgeInsets.all(62), child: Text('सरकारी Draft पढ़ने में त्रुटि: ${snapshot.error}'));
      if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
      final docs = snapshot.data!.docs.where((doc) {
        final x = doc.data();
        final required = x['type'] == 'job'
          ? ['name','nameHindi','posts','education','age','fee','formStart','deadline','documents','applyUrl','notificationUrl']
          : ['name','benefit','eligibility','documents','howToApply','applyUrl','sourceUrl'];
        return required.every((key) { final value = (x[key] ?? '').toString().trim(); return value.isNotEmpty && value != 'उपलब्ध नहीं' && value.toLowerCase() != 'not available'; });
      }).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 8), child: Text('सरकारी स्कीम और नौकरी Draft: ${docs.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
        if (docs.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('अभी कोई सरकारी स्कीम या नौकरी Draft नहीं है।')),
        ...docs.map((doc) {
          final data = doc.data();
          final isJob = data['type'] == 'job';
          final source = (data['sourceUrl'] ?? '').toString();
          final applyUrl = (data['applyUrl'] ?? '').toString();
          Widget detail(String label, Object? value) => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
              TextSpan(text: (value ?? 'उपलब्ध नहीं').toString(), style: const TextStyle(fontSize: 19, height: 1.45)),
            ])),
          );
          final title = (data['nameHindi'] ?? data['name'] ?? 'नाम उपलब्ध नहीं').toString();
          final department = (data['department'] ?? '').toString().trim();
          final sourceUrl = source.trim();
          final apply = applyUrl.trim();
          return Card(margin: const EdgeInsets.only(bottom: 20), child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 27, height: 1.25)),
              const SizedBox(height: 10),
              Text(isJob ? 'सरकारी नौकरी' : 'सरकारी योजना', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              if (department.isNotEmpty) detail('विभाग', department),
              if (isJob) ...[
                detail('पद', (data['posts'] ?? '').toString().replaceAll(' पद', '').replaceAll('पद', '').trim()),
                detail('पढ़ाई', data['education']),
                detail('उम्र', data['age']),
                detail('फीस', data['fee']),
                detail('फॉर्म शुरू', data['formStart']),
                detail('अंतिम तारीख', '${data['deadline'] ?? 'उपलब्ध नहीं'} ${data['deadlineTime'] ?? ''}'.trim()),
              ] else ...[
                detail('लाभ', data['benefit']),
                detail('कौन ले सकता है', data['eligibility']),
                detail('कहाँ आवेदन करें', data['howToApply']),
              ],
              detail('जरूरी कागज़', data['documents']),
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 8, children: [
                if (sourceUrl.startsWith('https://')) OutlinedButton.icon(onPressed: () => launchUrl(Uri.parse(sourceUrl), mode: LaunchMode.externalApplication), icon: const Icon(Icons.account_balance_outlined), label: const Text('सरकारी स्रोत खोलें', style: TextStyle(fontSize: 16))),
                if (apply.startsWith('https://') && apply != sourceUrl) FilledButton.tonalIcon(onPressed: () => launchUrl(Uri.parse(apply), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new), label: const Text('Apply लिंक खोलें', style: TextStyle(fontSize: 16))),
              ]),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton(onPressed: () => _acceptGovernmentDraft(doc), child: const Text('Accept')),
                OutlinedButton(onPressed: () => _rejectGovernmentDraft(doc), child: const Text('Reject')),
                OutlinedButton(onPressed: () => _alternativeGovernmentDraft(doc), child: const Text('दूसरा विकल्प')),
              ]),
            ]),
          ));
        }),
      ]);
    },
  );

  @override
  Widget build(BuildContext context) {
    final pending = _drafts.where((d) => d.status == 'pending').length;
    final applied = _drafts.where((d) => d.status == 'applied').length;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('governmentSchemeDrafts').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, governmentSnapshot) {
        final governmentCount = (governmentSnapshot.data?.docs ?? []).where((doc) {
          final data = doc.data();
          final required = data['type'] == 'job'
              ? ['name','nameHindi','posts','education','age','fee','formStart','deadline','documents','applyUrl','notificationUrl']
              : ['name','benefit','eligibility','documents','howToApply','applyUrl','sourceUrl'];
          return required.every((key) {
            final value = (data[key] ?? '').toString().trim();
            return value.isNotEmpty && value != 'उपलब्ध नहीं' && value.toLowerCase() != 'not available';
          });
        }).length;
        return Scaffold(
          appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('DRAFT BOX · इतिहास', maxLines: 1, overflow: TextOverflow.ellipsis))])),
          floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('नया Draft')),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          body: _loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
            onRefresh: _load,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 190), children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, AppTheme.emerald]),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.gold, width: 1.1),
                  boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.14), blurRadius: 14, offset: const Offset(0, 5))],
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _count('सरकारी Draft', governmentCount, AppTheme.gold),
                  _count('लंबित', pending, const Color(0xFFFFD98A)),
                  _count('लागू', applied, const Color(0xFFB8F0C8)),
                ]),
              ),
              _matchingDraftsEntry(),
              _governmentDrafts(),
              ..._drafts.map(_card),
              if (_drafts.isEmpty && governmentCount == 0)
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 30, 12, 24),
                  child: Column(children: [
                    Icon(Icons.drafts_outlined, size: 58, color: AppTheme.muted),
                    SizedBox(height: 14),
                    Text('अभी कोई प्रस्ताव या इतिहास नहीं है।', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text('नए प्रस्ताव और उनका पूरा इतिहास यहीं दिखाई देगा।', textAlign: TextAlign.center),
                  ]),
                ),
            ]),
          ),
        );
      },
    );
  }

  Widget _matchingDraftsEntry() => Card(
    margin: const EdgeInsets.only(bottom: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: AppTheme.gold.withOpacity(.65))),
    child: ListTile(
      leading: Icon(Icons.favorite_rounded, color: AppTheme.emerald, size: 30),
      title: Text('विवाह और सेवा मिलान प्रस्ताव', style: TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('Gemini के सुझाव, दोनों पक्षों की समीक्षा और सहमति के बाद Accept — सब यहीं से खोलें।'),
      trailing: Icon(Icons.chevron_right_rounded),
      onTap: _openMatchingDrafts,
    ),
  );

  Widget _count(String label, int value, Color color) => Column(children: [
    Text('$value', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: color)),
    Text(label, style: TextStyle(fontSize: 12, color: Colors.white70)),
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
            Expanded(child: Text(draft.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
            Chip(
              label: Text(draft.status == 'applied' ? 'लागू' : (draft.status == 'approved' ? 'मंजूर' : (draft.status == 'selected' ? 'AI ने चुना' : 'लंबित'))),
              backgroundColor: (draft.status == 'applied' || draft.status == 'approved') ? Colors.green.shade100 : (draft.status == 'selected' ? Colors.blue.shade100 : AppTheme.gold.withOpacity(0.18)),
            ),
          ]),
          SizedBox(height: 6),
          if (draft.agentName != null) ...[
            Text('तैयारकर्ता: ${draft.agentName}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
            SizedBox(height: 6),
          ],
          if (draft.imagePath != null && draft.imagePath!.isNotEmpty) ...[
            SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(draft.imagePath!),
                width: double.infinity,
                height: 300,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('पोस्टर की तस्वीर इस समय नहीं खुल सकी।'),
                ),
              ),
            ),
            SizedBox(height: 10),
          ],
          SelectableText(draft.details),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: Icon(Icons.copy_rounded),
              label: Text('टेक्स्ट कॉपी करें'),
              onPressed: () async {
                try {
                  await Clipboard.setData(ClipboardData(text: draft.details));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('ड्राफ्ट का टेक्स्ट कॉपी हो गया।')),
                    );
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('कॉपी नहीं हुआ। दोबारा प्रयास करें।')),
                    );
                  }
                }
              },
            ),
          ),
          Divider(height: 22),
          Text('विभाग: ${draft.category}'),
          Text('लागत: ${draft.costType} · ₹${draft.cost}'),
          Text('तारीख: ${draft.createdAt.toLocal().toString().substring(0, 16)}', style: TextStyle(fontSize: 11, color: AppTheme.adaptiveTextColor(AppTheme.muted))),
          SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ElevatedButton.icon(
                onPressed: busy || draft.status == 'applied' ? null : () => _approve(draft),
                icon: Icon(Icons.check_circle_outline),
                label: Text(busy ? 'प्रतीक्षा…' : (draft.status == 'applied' ? 'लागू हो चुका' : 'Accept')),
              ),
              OutlinedButton.icon(
                onPressed: busy || draft.status == 'applied' ? null : () => _reject(draft),
                icon: Icon(Icons.delete_outline),
                label: Text('Reject'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _alternative(draft),
                icon: Icon(Icons.auto_awesome),
                label: Text('दूसरा विकल्प'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  }
}), '').trim()),
                detail('पढ़ाई', data['education']),
                detail('उम्र', data['age']),
                detail('फीस', data['fee']),
                detail('आवेदन शुरू', data['formStart']),
                detail('अंतिम तारीख', '${data['deadline'] ?? 'उपलब्ध नहीं'} ${data['deadlineTime'] ?? ''}'.trim()),
              ] else ...[
                detail('लाभ', data['benefit']),
                detail('कौन ले सकता है', data['eligibility']),
                detail('कहाँ और कैसे आवेदन करें', data['howToApply']),
              ],
              detail('जरूरी कागज़', data['documents']),
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 8, children: [
                if (sourceUrl.startsWith('https://')) OutlinedButton.icon(onPressed: () => launchUrl(Uri.parse(sourceUrl), mode: LaunchMode.externalApplication), icon: const Icon(Icons.account_balance_outlined), label: const Text('सरकारी स्रोत खोलें', style: TextStyle(fontSize: 16))),
                if (apply.startsWith('https://') && apply != sourceUrl) FilledButton.tonalIcon(onPressed: () => launchUrl(Uri.parse(apply), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new), label: const Text('Apply लिंक खोलें', style: TextStyle(fontSize: 16))),
              ]),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton(onPressed: () => _acceptGovernmentDraft(doc), child: const Text('Accept')),
                OutlinedButton(onPressed: () => _rejectGovernmentDraft(doc), child: const Text('Reject')),
                OutlinedButton(onPressed: () => _alternativeGovernmentDraft(doc), child: const Text('दूसरा विकल्प')),
              ]),
            ]),
          ));
        }),
      ]);
    },
  );

  @override
  Widget build(BuildContext context) {
    final pending = _drafts.where((d) => d.status == 'pending').length;
    final applied = _drafts.where((d) => d.status == 'applied').length;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('governmentSchemeDrafts').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, governmentSnapshot) {
        final governmentCount = (governmentSnapshot.data?.docs ?? []).where((doc) {
          final data = doc.data();
          final required = data['type'] == 'job'
              ? ['name','nameHindi','posts','education','age','fee','formStart','deadline','documents','applyUrl','notificationUrl']
              : ['name','benefit','eligibility','documents','howToApply','applyUrl','sourceUrl'];
          return required.every((key) {
            final value = (data[key] ?? '').toString().trim();
            return value.isNotEmpty && value != 'उपलब्ध नहीं' && value.toLowerCase() != 'not available';
          });
        }).length;
        return Scaffold(
          appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('DRAFT BOX · इतिहास', maxLines: 1, overflow: TextOverflow.ellipsis))])),
          floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('नया Draft')),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          body: _loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
            onRefresh: _load,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 190), children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, AppTheme.emerald]),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.gold, width: 1.1),
                  boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.14), blurRadius: 14, offset: const Offset(0, 5))],
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _count('सरकारी Draft', governmentCount, AppTheme.gold),
                  _count('लंबित', pending, const Color(0xFFFFD98A)),
                  _count('लागू', applied, const Color(0xFFB8F0C8)),
                ]),
              ),
              _matchingDraftsEntry(),
              _governmentDrafts(),
              ..._drafts.map(_card),
              if (_drafts.isEmpty && governmentCount == 0)
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 30, 12, 24),
                  child: Column(children: [
                    Icon(Icons.drafts_outlined, size: 58, color: AppTheme.muted),
                    SizedBox(height: 14),
                    Text('अभी कोई प्रस्ताव या इतिहास नहीं है।', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text('नए प्रस्ताव और उनका पूरा इतिहास यहीं दिखाई देगा।', textAlign: TextAlign.center),
                  ]),
                ),
            ]),
          ),
        );
      },
    );
  }

  Widget _matchingDraftsEntry() => Card(
    margin: const EdgeInsets.only(bottom: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: AppTheme.gold.withOpacity(.65))),
    child: ListTile(
      leading: Icon(Icons.favorite_rounded, color: AppTheme.emerald, size: 30),
      title: Text('विवाह और सेवा मिलान प्रस्ताव', style: TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('Gemini के सुझाव, दोनों पक्षों की समीक्षा और सहमति के बाद Accept — सब यहीं से खोलें।'),
      trailing: Icon(Icons.chevron_right_rounded),
      onTap: _openMatchingDrafts,
    ),
  );

  Widget _count(String label, int value, Color color) => Column(children: [
    Text('$value', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: color)),
    Text(label, style: TextStyle(fontSize: 12, color: Colors.white70)),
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
            Expanded(child: Text(draft.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
            Chip(
              label: Text(draft.status == 'applied' ? 'लागू' : (draft.status == 'approved' ? 'मंजूर' : (draft.status == 'selected' ? 'AI ने चुना' : 'लंबित'))),
              backgroundColor: (draft.status == 'applied' || draft.status == 'approved') ? Colors.green.shade100 : (draft.status == 'selected' ? Colors.blue.shade100 : AppTheme.gold.withOpacity(0.18)),
            ),
          ]),
          SizedBox(height: 6),
          if (draft.agentName != null) ...[
            Text('तैयारकर्ता: ${draft.agentName}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
            SizedBox(height: 6),
          ],
          if (draft.imagePath != null && draft.imagePath!.isNotEmpty) ...[
            SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(draft.imagePath!),
                width: double.infinity,
                height: 300,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('पोस्टर की तस्वीर इस समय नहीं खुल सकी।'),
                ),
              ),
            ),
            SizedBox(height: 10),
          ],
          SelectableText(draft.details),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: Icon(Icons.copy_rounded),
              label: Text('टेक्स्ट कॉपी करें'),
              onPressed: () async {
                try {
                  await Clipboard.setData(ClipboardData(text: draft.details));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('ड्राफ्ट का टेक्स्ट कॉपी हो गया।')),
                    );
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('कॉपी नहीं हुआ। दोबारा प्रयास करें।')),
                    );
                  }
                }
              },
            ),
          ),
          Divider(height: 22),
          Text('विभाग: ${draft.category}'),
          Text('लागत: ${draft.costType} · ₹${draft.cost}'),
          Text('तारीख: ${draft.createdAt.toLocal().toString().substring(0, 16)}', style: TextStyle(fontSize: 11, color: AppTheme.adaptiveTextColor(AppTheme.muted))),
          SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ElevatedButton.icon(
                onPressed: busy || draft.status == 'applied' ? null : () => _approve(draft),
                icon: Icon(Icons.check_circle_outline),
                label: Text(busy ? 'प्रतीक्षा…' : (draft.status == 'applied' ? 'लागू हो चुका' : 'Accept')),
              ),
              OutlinedButton.icon(
                onPressed: busy || draft.status == 'applied' ? null : () => _reject(draft),
                icon: Icon(Icons.delete_outline),
                label: Text('Reject'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _alternative(draft),
                icon: Icon(Icons.auto_awesome),
                label: Text('दूसरा विकल्प'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  }
}