import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/reward_month_rules.dart';
import '../theme/app_theme.dart';
import 'admin_orders_screen.dart';

class AdminRewardsScreen extends StatefulWidget {
  const AdminRewardsScreen({super.key});
  @override
  State<AdminRewardsScreen> createState() => _AdminRewardsScreenState();
}

class _AdminRewardsScreenState extends State<AdminRewardsScreen> {
  final _brand = TextEditingController(text: 'SWAD KA JADU');
  final _title = TextEditingController(text: 'विशेष ग्राहक सम्मान');
  final _tagline = TextEditingController(text: 'स्वाद, विश्वास और सम्मान');
  final _seal = TextEditingController(text: 'सम्मानित ग्राहक');
  bool _showPhoto = true;
  bool _showCustomerId = true;
  bool _showGender = false;
  bool _loading = true;
  bool _saving = false;
  bool _recordingCashback = false;
  String _cashbackFilter = 'all';
  String _customerSearch = '';
  String _applicationFilter = 'all';
  String _recordSearch = '';

  @override
  void initState() {
    super.initState();
    _loadDesign();
  }

  @override
  void dispose() {
    _brand.dispose();
    _title.dispose();
    _tagline.dispose();
    _seal.dispose();
    super.dispose();
  }

  Future<void> _loadDesign() async {
    try {
      final snap = await FirebaseFirestore.instance.doc('rewardSettings/current').get();
      final d = snap.data() ?? {};
      _brand.text = (d['brandName'] ?? _brand.text).toString();
      _title.text = (d['cardTitle'] ?? _title.text).toString();
      _tagline.text = (d['tagline'] ?? _tagline.text).toString();
      _seal.text = (d['sealText'] ?? _seal.text).toString();
      _showPhoto = d['showPhoto'] != false;
      _showCustomerId = d['showCustomerId'] != false;
      _showGender = d['showGender'] == true;
    } catch (error) {
      debugPrint('Reward card design load failed: $error');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveDesign() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.doc('rewardSettings/current').set({
        'brandName': _brand.text.trim(),
        'cardTitle': _title.text.trim(),
        'tagline': _tagline.text.trim(),
        'sealText': _seal.text.trim(),
        'showPhoto': _showPhoto,
        'showCustomerId': _showCustomerId,
        'showGender': _showGender,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सम्मान कार्ड का डिज़ाइन सेव हो गया।')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('डिज़ाइन सेव नहीं हुआ। Firestore नियम जाँचें।')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _review(DocumentSnapshot<Map<String, dynamic>> doc, String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(status == 'approved' ? 'सम्मान कार्ड मंज़ूर करें?' : 'आवेदन अस्वीकार करें?'),
        content: const Text('ग्राहक का आवेदन और फोटो जाँचकर ही निर्णय लें।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('वापस')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('पुष्टि करें')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final data = doc.data() ?? {};
    final customerNumber = data['customerNumber'];
    if (status == 'approved' && customerNumber is! int) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ग्राहक आईडी सत्यापित नहीं हुई; कार्ड जारी नहीं किया।')));
      return;
    }
    if (status == 'approved') {
      try {
        final currentMonth = RewardMonthRules.monthKey(DateTime.now());
        if (data['month'] != currentMonth) {
          throw StateError('यह आवेदन वर्तमान महीने का नहीं है।');
        }
        final uid = (data['uid'] ?? '').toString();
        final orders = await FirebaseFirestore.instance.collection('orders').where('uid', isEqualTo: uid).get();
        final completed = <DateTime>[];
        for (final order in orders.docs) {
          final row = order.data();
          final stamp = row['completedAt'];
          if (row['orderStatus'] == 'completed' && row['paymentStatus'] == 'verified' && stamp is Timestamp) {
            completed.add(stamp.toDate());
          }
        }
        final count = RewardMonthRules.countForMonth(completed, DateTime.now());
        if (count < RewardMonthRules.honorPassOrders) {
          throw StateError('30 सत्यापित और पूर्ण मासिक ऑर्डर पूरे नहीं हैं। कार्ड जारी नहीं किया।');
        }
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
        return;
      }
    }
    try {
      await doc.reference.update({
        'status': status,
        if (status == 'approved') 'cardNumber': 'SKJ-HON-${customerNumber.toString().padLeft(6, '0')}-${(data['month'] ?? '').toString().replaceAll('-', '')}',
        if (status == 'approved') 'approvedAt': FieldValue.serverTimestamp(),
        'reviewedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status == 'approved' ? 'सम्मान कार्ड मंज़ूर और जारी हुआ।' : 'आवेदन अस्वीकार किया गया।')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('आवेदन की स्थिति अपडेट नहीं हुई।')));
    }
  }


  Future<void> _addCashbackRecord(QueryDocumentSnapshot<Map<String, dynamic>> customer) async {
    final data = customer.data();
    QuerySnapshot<Map<String, dynamic>> orders;
    QuerySnapshot<Map<String, dynamic>> records;
    try {
      orders = await FirebaseFirestore.instance.collection('orders')
          .where('uid', isEqualTo: customer.id).get();
      records = await FirebaseFirestore.instance.collection('cashbackRecords')
          .where('uid', isEqualTo: customer.id).get();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ऑर्डर या कैशबैक रिकॉर्ड लोड नहीं हुए।')));
      return;
    }
    if (!mounted) return;
    final used = records.docs.where((doc) => doc.data()['status'] != 'rejected')
        .map((doc) => doc.data()['orderId']).toSet();
    final eligible = orders.docs.where((doc) {
      if (used.contains(doc.id)) return false;
      final d = doc.data();
      final completed = d['completedAt'];
      return d['orderStatus'] == 'completed' &&
          d['paymentStatus'] == 'verified' &&
          completed is Timestamp &&
          !RewardMonthRules.cashbackDue(completed.toDate()).isAfter(DateTime.now());
    }).toList();
    if (eligible.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('24 घंटे पुराने पात्र ऑर्डर नहीं मिले या उनका कैशबैक पहले से दर्ज है।')));
      return;
    }
    String? selectedOrder;
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('कैशबैक रिकॉर्ड जोड़ें'),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('ग्राहक: ${data['name'] ?? '—'}'),
          Text('UPI: ${data['cashbackUpiId'] ?? 'नहीं दिया गया'}'),
          StatefulBuilder(builder: (context, setDialogState) => DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'संबंधित ऑर्डर'),
            isExpanded: true,
            value: selectedOrder,
            items: eligible.map((doc) => DropdownMenuItem(value: doc.id, child: Text(doc.id, overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) => setDialogState(() => selectedOrder = value),
          )),
          TextField(controller: amountController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'राशि ₹5 से ₹50')),
          TextField(controller: noteController, maxLength: 300, decoration: InputDecoration(labelText: 'नोट (वैकल्पिक)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text('रद्द करें')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text('रिकॉर्ड सेव करें')),
        ],
      ),
    );
    if (accepted != true) {
      amountController.dispose();
      noteController.dispose();
      return;
    }
    final amount = double.tryParse(amountController.text.trim());
    if (selectedOrder == null) {
      amountController.dispose();
      noteController.dispose();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('संबंधित ऑर्डर चुनें।')));
      return;
    }
    if (amount == null || !amount.isFinite || amount < 5 || amount > 50) {
      amountController.dispose();
      noteController.dispose();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('राशि ₹5 से ₹50 के बीच दर्ज करें।')));
      return;
    }
    if (_recordingCashback) {
      amountController.dispose();
      noteController.dispose();
      return;
    }
    setState(() => _recordingCashback = true);
    try {
      await FirebaseFirestore.instance.collection('cashbackRecords').add({
        'uid': customer.id,
        'orderId': selectedOrder,
        'customerName': (data['name'] ?? '').toString(),
        'customerId': data['customerNumber'] is int
            ? 'SKJ-CUS-${(data['customerNumber'] as int).toString().padLeft(6, '0')}'
            : '',
        'amount': amount,
        'status': 'pending',
        'note': noteController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कैशबैक रिकॉर्ड बन गया। भुगतान करने के बाद इसे पूरा चिह्नित करें।')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कैशबैक रिकॉर्ड सेव नहीं हुआ।')));
    } finally {
      amountController.dispose();
      noteController.dispose();
      if (mounted) setState(() => _recordingCashback = false);
    }
  }

  String _cashbackStatusLabel(String status) {
    switch (status) {
      case 'paid': return 'भुगतान दर्ज';
      case 'rejected': return 'अस्वीकृत';
      case 'pending': return 'लंबित';
      default: return 'स्थिति उपलब्ध नहीं';
    }
  }

  String _indiaDate(Timestamp value) {
    final d = RewardMonthRules.inIndia(value.toDate());
    return '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
  }

  Future<void> _updateCashbackRecord(DocumentSnapshot<Map<String, dynamic>> record, String status) async {
    String? paymentReference;
    if (status == 'rejected') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('कैशबैक अस्वीकार करें?'),
          content: const Text('इस रिकॉर्ड को अस्वीकार करने से पहले ग्राहक और ऑर्डर का विवरण जाँच लें।'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('वापस')),
            ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('अस्वीकार करें')),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (status == 'paid') {
      final referenceController = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('भुगतान की पुष्टि'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('क्या आपने ग्राहक को वास्तव में कैशबैक भेज दिया है और बैंक या UPI में सफल भुगतान जाँच लिया है?'),
            TextField(controller: referenceController, maxLength: 100,
              decoration: const InputDecoration(labelText: 'UPI / बैंक संदर्भ (वैकल्पिक)')),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('नहीं')),
            ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('हाँ, भुगतान हो गया')),
          ],
        ),
      );
      paymentReference = referenceController.text.trim();
      referenceController.dispose();
      if (confirmed != true || !mounted) return;
    }
    try {
      await record.reference.update({
        'status': status,
        if (paymentReference != null && paymentReference.isNotEmpty) 'paymentReference': paymentReference,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कैशबैक रिकॉर्ड अपडेट हुआ।')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कैशबैक रिकॉर्ड अपडेट नहीं हुआ।')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ग्राहक लाभ एवं सम्मान')),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : ListView(padding: const EdgeInsets.all(16), children: [
        const Card(child: Padding(padding: EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('मासिक पात्रता', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('गिनती हर महीने की पहली तारीख को भारतीय समय के अनुसार नए सिरे से शुरू होती है। केवल सत्यापित भुगतान वाले पूर्ण ऑर्डर गिने जाते हैं।'),
          ],
        ))),
        ListTile(title: const Text('विशेष ऑफर'), subtitle: Text('${RewardMonthRules.specialOfferOrders} सफल मासिक ऑर्डर')),
        ListTile(title: const Text('विशेष सम्मान पत्र'), subtitle: Text('${RewardMonthRules.honorPassOrders} सफल मासिक ऑर्डर')),
        ListTile(title: const Text('कैशबैक देय समय'), subtitle: Text('${RewardMonthRules.cashbackDelay.inHours} घंटे बाद; भुगतान अभी मैन्युअल सत्यापन पर निर्भर है')),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('सम्मान कार्ड डिज़ाइन', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.forest)),
            TextField(controller: _brand, decoration: const InputDecoration(labelText: 'ब्रांड नाम')),
            TextField(controller: _title, decoration: const InputDecoration(labelText: 'कार्ड शीर्षक')),
            TextField(controller: _tagline, decoration: const InputDecoration(labelText: 'टैगलाइन')),
            TextField(controller: _seal, decoration: const InputDecoration(labelText: 'वर्चुअल सील पर टेक्स्ट')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: _showPhoto, onChanged: (v) => setState(() => _showPhoto = v), title: const Text('ग्राहक फोटो दिखाएँ')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: _showCustomerId, onChanged: (v) => setState(() => _showCustomerId = v), title: const Text('ग्राहक आईडी दिखाएँ')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: _showGender, onChanged: (v) => setState(() => _showGender = v), title: const Text('जेंडर दिखाएँ')),
            ElevatedButton.icon(onPressed: _saving ? null : _saveDesign, icon: const Icon(Icons.save_rounded), label: Text(_saving ? 'सेव हो रहा है…' : 'डिज़ाइन सेव करें')),
          ]),
        )),
        const SizedBox(height: 12),
        const Text('ग्राहक आवेदन', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.forest)),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('honorApplications').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Text('आवेदन सूची नहीं खुली। Firestore नियम जाँचें।');
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            if (snapshot.data!.docs.isEmpty) return const Text('अभी कोई आवेदन नहीं आया।');
            final all = snapshot.data!.docs;
            final pending = all.where((doc) => doc.data()['status'] == 'pending').length;
            final approved = all.where((doc) => doc.data()['status'] == 'approved').length;
            final rejected = all.where((doc) => doc.data()['status'] == 'rejected').length;
            final visible = all.where((doc) => _applicationFilter == 'all' || doc.data()['status'] == _applicationFilter).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('लंबित: $pending · मंज़ूर: $approved · अस्वीकृत: $rejected'),
              Wrap(spacing: 6, children: [
                for (final entry in const {'all': 'सभी', 'pending': 'लंबित', 'approved': 'मंज़ूर', 'rejected': 'अस्वीकृत'}.entries)
                  ChoiceChip(label: Text(entry.value), selected: _applicationFilter == entry.key,
                    onSelected: (_) => setState(() => _applicationFilter = entry.key)),
              ]),
              if (visible.isEmpty) const Text('इस स्थिति का कोई आवेदन नहीं है।'),
              ...visible.map((doc) {
              final d = doc.data();
              final photo = d['photoBase64'];
              return Card(child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (photo is String)
                    Center(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(base64Decode(photo), height: 150, fit: BoxFit.cover))),
                  Text((d['name'] ?? 'ग्राहक').toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  Text('ग्राहक आईडी: ${d['customerId'] ?? '—'}'),
                  Text('मोबाइल: ${d['phone'] ?? '—'} · ${d['gender'] ?? ''}'),
                  Text('माह: ${d['month'] ?? '—'} · स्थिति: ${d['status'] ?? 'pending'}'),
                  if (d['status'] == 'pending') Wrap(spacing: 8, children: [
                    ElevatedButton(onPressed: () => _review(doc, 'approved'), child: const Text('मंज़ूर करें')),
                    OutlinedButton(onPressed: () => _review(doc, 'rejected'), child: const Text('अस्वीकार करें')),
                  ]),
                  if (d['status'] == 'approved') Text('कार्ड क्रमांक: ${d['cardNumber'] ?? '—'}'),
                ]),
              ));
            }),
            ]);
          },
        ),
        const SizedBox(height: 12),
        const Text('कैशबैक प्रबंधन', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.forest)),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('customers').snapshots(),
          builder: (context, customers) {
            if (customers.hasError) return const Text('ग्राहक कैशबैक विवरण उपलब्ध नहीं हैं।');
            if (!customers.hasData) return const LinearProgressIndicator();
            final docs = customers.data!.docs.toList()
              ..sort((a, b) => (a.data()['name'] ?? '').toString().compareTo((b.data()['name'] ?? '').toString()));
            final query = _customerSearch.trim().toLowerCase();
            final visible = docs.where((customer) {
              final d = customer.data();
              return query.isEmpty || [
                d['name'], d['phone'], d['cashbackUpiId'], d['customerNumber'], customer.id,
              ].any((value) => (value ?? '').toString().toLowerCase().contains(query));
            }).toList();
            return Column(children: [
              TextField(
                decoration: const InputDecoration(labelText: 'ग्राहक खोजें', hintText: 'नाम, मोबाइल, UPI या ग्राहक नंबर', prefixIcon: Icon(Icons.search)),
                onChanged: (value) => setState(() => _customerSearch = value),
              ),
              Text('ग्राहक: ${visible.length} / ${docs.length}'),
              if (visible.isEmpty) const Text('कोई ग्राहक नहीं मिला।'),
              ...visible.map((customer) {
              final d = customer.data();
              return Card(child: ListTile(
                title: Text((d['name'] ?? 'ग्राहक').toString()),
                subtitle: Text('मोबाइल: ${d['phone'] ?? '—'}\nUPI: ${(d['cashbackUpiId'] ?? '').toString().isEmpty ? 'नहीं दिया गया' : d['cashbackUpiId']}'),
                trailing: IconButton(
                  tooltip: 'कैशबैक रिकॉर्ड जोड़ें',
                  onPressed: _recordingCashback ? null : () => _addCashbackRecord(customer),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ));
            }),
            ]);
          },
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('cashbackRecords').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, records) {
            if (records.hasError) return const Text('कैशबैक रिकॉर्ड लोड नहीं हुए।');
            if (!records.hasData) return const LinearProgressIndicator();
            if (records.data!.docs.isEmpty) return const Text('अभी कोई कैशबैक रिकॉर्ड नहीं है।');
            final all = records.data!.docs;
            final pending = all.where((doc) => doc.data()['status'] == 'pending').length;
            final paid = all.where((doc) => doc.data()['status'] == 'paid').length;
            final rejected = all.where((doc) => doc.data()['status'] == 'rejected').length;
            final paidTotal = all.where((doc) => doc.data()['status'] == 'paid')
                .fold<double>(0, (sum, doc) => sum + ((doc.data()['amount'] as num?)?.toDouble() ?? 0));
            final pendingTotal = all.where((doc) => doc.data()['status'] == 'pending')
                .fold<double>(0, (sum, doc) => sum + ((doc.data()['amount'] as num?)?.toDouble() ?? 0));
            final query = _recordSearch.trim().toLowerCase();
            final visible = all.where((doc) {
              final d = doc.data();
              return (_cashbackFilter == 'all' || d['status'] == _cashbackFilter) &&
                  (query.isEmpty || [d['customerName'], d['customerId'], d['orderId'], d['paymentReference']]
                      .any((value) => (value ?? '').toString().toLowerCase().contains(query)));
            }).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('कैशबैक सारांश', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('लंबित: $pending · ₹${pendingTotal.toStringAsFixed(2)}'),
                  Text('भुगतान दर्ज: $paid · ₹${paidTotal.toStringAsFixed(2)}'),
                  Text('अस्वीकृत: $rejected'),
                  TextField(
                    decoration: const InputDecoration(labelText: 'रिकॉर्ड खोजें', hintText: 'नाम, ग्राहक आईडी, ऑर्डर या संदर्भ', prefixIcon: Icon(Icons.search)),
                    onChanged: (value) => setState(() => _recordSearch = value),
                  ),
                  Text('मिले रिकॉर्ड: ${visible.length} / ${all.length}'),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, children: [
                    for (final entry in const {'all': 'सभी', 'pending': 'लंबित', 'paid': 'भुगतान', 'rejected': 'अस्वीकृत'}.entries)
                      ChoiceChip(label: Text(entry.value), selected: _cashbackFilter == entry.key,
                        onSelected: (_) => setState(() => _cashbackFilter = entry.key)),
                  ]),
                ],
              ))),
              if (visible.isEmpty) const Text('इस स्थिति का कोई रिकॉर्ड नहीं है।'),
              ...visible.map((doc) {
              final d = doc.data();
              return Card(child: ListTile(
                title: Text('${d['customerName'] ?? 'ग्राहक'} · ₹${(d['amount'] as num?)?.toStringAsFixed(2) ?? '0.00'}'),
                subtitle: Text(
                  '${d['customerId'] ?? ''} · ${_cashbackStatusLabel((d['status'] ?? 'pending').toString())}\n${d['note'] ?? ''}' +
                  '\nऑर्डर: ${d['orderId'] ?? '—'}' +
                  (d['status'] == 'paid' && d['updatedAt'] is Timestamp ? '\nभुगतान दर्ज: ${_indiaDate(d['updatedAt'] as Timestamp)}' : '') +
                  ((d['paymentReference'] ?? '').toString().isNotEmpty ? '\nसंदर्भ: ${d['paymentReference']}' : ''),
                ),
                isThreeLine: true,
                trailing: d['status'] == 'pending'
                  ? PopupMenuButton<String>(
                      onSelected: (value) => _updateCashbackRecord(doc, value),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'paid', child: Text('भुगतान पूरा')),
                        PopupMenuItem(value: 'rejected', child: Text('अस्वीकार')),
                      ],
                    )
                  : Text(_cashbackStatusLabel((d['status'] ?? '').toString())),
              ));
            }),
            ]);
          },
        ),
        const SizedBox(height: 12),
        Card(child: ListTile(
          leading: const Icon(Icons.receipt_long),
          title: const Text('ऑर्डर नियंत्रण'),
          subtitle: const Text('भुगतान सत्यापन और ऑर्डर पूर्ण होने की स्थिति'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminOrdersScreen())),
        )),
        const Text('कैशबैक का वास्तविक भुगतान अभी इस ऐप से अपने-आप नहीं होता। ग्राहक इतिहास में केवल एडमिन द्वारा दर्ज रिकॉर्ड दिखेंगे।'),
      ]),
  );
}
