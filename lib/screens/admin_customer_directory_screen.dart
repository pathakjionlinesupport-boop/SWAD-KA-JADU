import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../theme/app_theme.dart';

/// Read-only customer directory for the two verified owner accounts.
/// Firestore security rules independently enforce the same admin allowlist.
class AdminCustomerDirectoryScreen extends StatefulWidget {
  const AdminCustomerDirectoryScreen({super.key});

  @override
  State<AdminCustomerDirectoryScreen> createState() =>
      _AdminCustomerDirectoryScreenState();
}

class _AdminCustomerDirectoryScreenState
    extends State<AdminCustomerDirectoryScreen> {
  static const _approvedEmails = {
    'swadkajaaduindia@gmail.com',
    'pathakjionlinesupport@gmail.com',
  };

  final _search = TextEditingController();
  late Future<List<Map<String, dynamic>>> _customersFuture;

  bool get _isApprovedAdmin {
    final user = FirebaseAuth.instance.currentUser;
    return user != null &&
        user.emailVerified &&
        _approvedEmails.contains(user.email?.toLowerCase());
  }

  @override
  void initState() {
    super.initState();
    _customersFuture = _loadCustomers();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadCustomers() async {
    if (!_isApprovedAdmin) {
      throw StateError('इस सूची को देखने की अनुमति नहीं है।');
    }
    final snapshot =
        await FirebaseFirestore.instance.collection('customers').get();
    final customers = snapshot.docs.map((document) {
      final data = document.data();
      return <String, dynamic>{
        'customerNumber': data['customerNumber'],
        'name': data['name'],
        'phone': data['phone'],
        'email': data['email'],
        'createdAt': data['createdAt'],
        'cashbackUpiId': data['cashbackUpiId'],
        'cashbackQrBase64': data['cashbackQrBase64'],
      };
    }).toList();

    customers.sort((a, b) {
      final aNumber = a['customerNumber'];
      final bNumber = b['customerNumber'];
      if (aNumber is int && bNumber is int) {
        return aNumber.compareTo(bNumber);
      }
      return (a['name'] ?? '').toString().compareTo(
            (b['name'] ?? '').toString(),
          );
    });
    return customers;
  }

  void _refresh() {
    setState(() => _customersFuture = _loadCustomers());
  }

  String _customerId(dynamic number) {
    if (number is! int || number < 1) return 'आईडी उपलब्ध नहीं';
    return 'SKJ${number.toString().padLeft(6, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (!_isApprovedAdmin) {
      return Scaffold(
        appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('ग्राहक सूची', maxLines: 1, overflow: TextOverflow.ellipsis))])),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'इस सूची को देखने के लिए स्वीकृत और सत्यापित एडमिन Gmail से प्रवेश जरूरी है।',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('पंजीकृत ग्राहक सूची'),
        actions: [
          IconButton(
            tooltip: 'रिफ्रेश करें',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'नाम, ग्राहक आईडी, मोबाइल या ईमेल खोजें',
                suffixIcon: IconButton(
                  tooltip: 'खोज साफ करें',
                  onPressed: () {
                    _search.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _customersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off_rounded, size: 42),
                          const SizedBox(height: 10),
                          const Text(
                            'ग्राहक सूची लोड नहीं हो सकी। Firestore डेटाबेस और प्रकाशित सुरक्षा नियम जाँचें।',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('दोबारा प्रयास करें'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final customers = snapshot.data ?? const [];
                final query = _search.text.trim().toLowerCase();
                final filtered = customers.where((customer) {
                  final number = _customerId(customer['customerNumber']);
                  final values = [
                    customer['name'],
                    customer['phone'],
                    customer['email'],
                    number,
                  ];
                  return query.isEmpty ||
                      values.any((value) =>
                          value?.toString().toLowerCase().contains(query) ??
                          false);
                }).toList();

                if (customers.isEmpty) {
                  return const Center(
                    child: Text('अभी कोई पंजीकृत ग्राहक रिकॉर्ड उपलब्ध नहीं है।'),
                  );
                }
                if (filtered.isEmpty) {
                  return const Center(child: Text('कोई ग्राहक नहीं मिला।'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final customer = filtered[index];
                    final name = (customer['name'] ?? 'नाम उपलब्ध नहीं')
                        .toString();
                    final phone = (customer['phone'] ?? '').toString();
                    final email = (customer['email'] ?? '').toString();
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.emerald.withOpacity(.12),
                          child: const Icon(
                            Icons.person_rounded,
                            color: AppTheme.emerald,
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_customerId(customer['customerNumber'])),
                              if (phone.isNotEmpty) Text('मोबाइल: $phone'),
                              if (email.isNotEmpty) Text(email),
                              if ((customer['cashbackUpiId'] ?? '').toString().isNotEmpty)
                                Text('कैशबैक UPI: ${customer['cashbackUpiId']}'),
                              if ((customer['cashbackQrBase64'] ?? '').toString().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Builder(builder: (context) {
                                    try {
                                      final bytes = base64Decode(customer['cashbackQrBase64'] as String);
                                      return ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.memory(bytes, height: 100, width: 100, fit: BoxFit.contain),
                                      );
                                    } catch (_) {
                                      return const Text('कैशबैक QR फोटो पढ़ी नहीं जा सकी।');
                                    }
                                  }),
                                ),
                            ],
                          ),
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
