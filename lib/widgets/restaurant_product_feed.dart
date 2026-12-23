import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Public catalogue of seller-created restaurant products.
/// Only approved products are queried; availability/category are then filtered.
class RestaurantProductFeed extends StatelessWidget {
  const RestaurantProductFeed({super.key, this.categoryId});
  final String? categoryId;

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return const SizedBox.shrink();
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('restaurantProducts')
          .where('status', isEqualTo: 'approved').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(padding: const EdgeInsets.all(14),
            child: Text(hi ? 'रेस्टोरेंट प्रोडक्ट अभी लोड नहीं हुए।' : 'Restaurant products could not be loaded.'));
        }
        if (!snapshot.hasData) return const Padding(
          padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator()));
        final products = snapshot.data!.docs.where((doc) {
          final data = doc.data();
          return data['available'] == true &&
              (categoryId == null || data['categoryId'] == categoryId);
        }).toList();
        if (products.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 18),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(hi ? 'रेस्टोरेंट और होटल के प्रोडक्ट' : 'Restaurant & hotel products',
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest),
                fontSize: 18, fontWeight: FontWeight.w900))),
          const SizedBox(height: 5),
          ...products.map((doc) {
            final data = doc.data();
            final name = (data['name'] as String? ?? '').trim();
            final seller = (data['businessName'] as String? ?? '').trim();
            final city = (data['city'] as String? ?? '').trim();
            final state = (data['state'] as String? ?? '').trim();
            final location = [city, state].where((v) => v.isNotEmpty).join(', ');
            final photo = (data['imageUrl'] as String? ?? '').trim();
            final price = (data['price'] as num?)?.toDouble() ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 9),
              child: ListTile(
                contentPadding: const EdgeInsets.all(9),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(width: 68, height: 68,
                    child: photo.startsWith('https://')
                      ? Image.network(photo, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: AppTheme.emerald))
                      : const Icon(Icons.restaurant, color: AppTheme.emerald)),
                ),
                title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(seller.isEmpty ? (hi ? 'रेस्टोरेंट विक्रेता' : 'Restaurant seller') : seller,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald), fontWeight: FontWeight.w700)),
                  if (location.isNotEmpty) Text(location, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('₹${price.toStringAsFixed(2)}',
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900)),
                ]),
                isThreeLine: true,
                trailing: const Icon(Icons.storefront_outlined, color: AppTheme.emerald),
                onTap: seller.isEmpty ? null : () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => RestaurantStorefrontScreen(
                    ownerUid: data['ownerUid'] as String? ?? '', businessName: seller))),
              ),
            );
          }),
        ]);
      },
    );
  }
}

class RestaurantStorefrontScreen extends StatelessWidget {
  const RestaurantStorefrontScreen({super.key, required this.ownerUid, required this.businessName});
  final String ownerUid;
  final String businessName;

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    if (Firebase.apps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(businessName)),
        body: Center(child: Text(hi ? 'स्टोर अभी उपलब्ध नहीं है।' : 'Store is currently unavailable.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(businessName, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('restaurantProducts')
          .where('status', isEqualTo: 'approved').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(hi ? 'स्टोर की जानकारी नहीं खुली।' : 'Store could not be loaded.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final products = snapshot.data!.docs.where((d) {
            final x = d.data();
            return x['ownerUid'] == ownerUid && x['available'] == true;
          }).toList();
          if (products.isEmpty) return Center(child: Text(hi ? 'अभी कोई उपलब्ध प्रोडक्ट नहीं है।' : 'No available products yet.'));
          final first = products.first.data();
          final city = (first['city'] as String? ?? '').trim();
          final state = (first['state'] as String? ?? '').trim();
          return ListView(padding: const EdgeInsets.all(14), children: [
            Card(child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.storefront_rounded)),
              title: Text(businessName, style: const TextStyle(fontWeight: FontWeight.w900)),
              subtitle: Text([city, state].where((v) => v.isNotEmpty).join(', ')),
            )),
            Text(hi ? 'इस रेस्टोरेंट के प्रोडक्ट' : 'Products from this restaurant',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            const SizedBox(height: 8),
            ...products.map((doc) {
              final p = doc.data();
              final photo = (p['imageUrl'] as String? ?? '').trim();
              return Card(child: ListTile(
                leading: SizedBox(width: 58, height: 58, child: photo.startsWith('https://')
                  ? Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.restaurant))
                  : const Icon(Icons.restaurant)),
                title: Text(p['name'] as String? ?? ''),
                subtitle: Text('₹${((p['price'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)}'),
              ));
            }),
          ]);
        },
      ),
    );
  }
}
