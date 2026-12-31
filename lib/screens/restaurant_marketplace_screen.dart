import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/food_city_access_gate.dart';
import '../widgets/service_brand_poster.dart';
import 'catering_booking_screen.dart';
import '../utils/service_localization.dart';

class RestaurantMarketplaceScreen extends StatelessWidget {
  const RestaurantMarketplaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return FoodCityAccessGate(child: Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'रेस्टोरेंट और होटल' : 'Restaurants & Hotels'),
        centerTitle: true,
        actions: [
          const CustomerChatAction(),
          IconButton(
            tooltip: hi ? 'विक्रेता पैनल' : 'Seller panel',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RestaurantPartnerScreen())),
            icon: const Icon(Icons.storefront_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Builder(builder: (context) => FoodCityScope.canOrderOf(context)
            ? const SizedBox.shrink()
            : const FoodServiceAvailabilityNotice()),
        Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 0), child: ServiceBrandPoster(brand: 'food', compact: true, titleOverride: hi ? 'स्वाद का जादू' : 'Swad Ka Jadu')),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF0B4935), Color(0xFF082D22)]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.gold.withOpacity(.85)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(hi ? 'हर स्वाद, हर मौके के लिए' : 'Something delicious for every occasion',
                style: const TextStyle(color: Color(0xFFFFD978), fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text(hi ? 'शुद्ध शाकाहारी भोजन • ताज़ा नाश्ता • रोज़ाना थाली • विशेष दावत'
                : 'Pure vegetarian meals • Fresh breakfast • Daily thalis • Special feasts',
                style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.4)),
              const SizedBox(height: 12),
              Wrap(spacing: 7, runSpacing: 7, children: [
                _foodCategory(hi ? 'थाली' : 'Thalis', Icons.rice_bowl_rounded),
                _foodCategory(hi ? 'नाश्ता' : 'Breakfast', Icons.free_breakfast_rounded),
                _foodCategory(hi ? 'मिठाई' : 'Sweets', Icons.cake_rounded),
                _foodCategory(hi ? 'पेय' : 'Beverages', Icons.local_cafe_rounded),
                _foodCategory(hi ? 'दावत' : 'Feasts', Icons.dinner_dining_rounded),
              ]),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(hi ? 'खास भोजन सेवाएँ' : 'Special food services',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900,
                color: AppTheme.adaptiveTextColor(AppTheme.forest))),
            const SizedBox(height: 9),
            SizedBox(height: 142, child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _foodServiceTile(context, hi, 'टिफिन सर्विस', 'Daily Tiffin', 'assets/images/16_tiffin_service.jpg', Icons.lunch_dining_rounded),
                _foodServiceTile(context, hi, 'बल्क ऑर्डर', 'Bulk Orders', 'assets/images/17_bulk_order.jpg', Icons.groups_rounded),
                _foodServiceTile(context, hi, 'कस्टमाइज्ड थाली', 'Custom Thali', 'assets/images/18_custom_thali.jpg', Icons.dinner_dining_rounded),
                _foodServiceTile(context, hi, 'कस्टमाइज्ड नाश्ता', 'Custom Breakfast', 'assets/images/19_custom_breakfast.jpg', Icons.free_breakfast_rounded),
              ],
            )),
          ]),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('restaurantProducts')
              .where('status', isEqualTo: 'approved').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(hi ? 'प्रोडक्ट सूची अभी नहीं खुल सकी।' : 'Products could not be loaded.'),
              ));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final selectedCity = (FoodCityScope.maybeOf(context) ?? 'Haridwar').trim().toLowerCase();
              final docs = snapshot.data!.docs.where((d) =>
                d.data()['available'] == true &&
                ((d.data()['city'] ?? 'Haridwar').toString().trim().toLowerCase() == selectedCity)
              ).toList();
              if (docs.isEmpty) return ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withOpacity(.10),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.gold.withOpacity(.55)),
                    ),
                    child: Column(children: [
                      const Icon(Icons.restaurant_menu_rounded, size: 48, color: AppTheme.emerald),
                      const SizedBox(height: 12),
                      Text(hi ? 'आपकी पसंद का स्वाद यहीं मिलेगा' : 'Your next favourite meal starts here',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 19, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 7),
                      Text(hi ? 'मेन्यू और उपलब्धता की जानकारी जल्द अपडेट होगी।' : 'Menu and availability details will be updated soon.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.4)),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  Text(hi ? 'लोकप्रिय श्रेणियाँ' : 'Explore food categories',
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  _foodFeature(hi ? 'रोज़ाना की थाली' : 'Everyday Thali', hi ? 'घर जैसा संतुलित शाकाहारी भोजन।' : 'Balanced vegetarian comfort food.', Icons.rice_bowl_rounded),
                  _foodFeature(hi ? 'नाश्ता और हल्का भोजन' : 'Breakfast & Light Bites', hi ? 'दिन की शुरुआत स्वाद के साथ।' : 'A fresh start to your day.', Icons.free_breakfast_rounded),
                  _foodFeature(hi ? 'मिठाई और पेय' : 'Sweets & Beverages', hi ? 'मीठे पल और ताज़गी भरे पेय।' : 'Sweet treats and refreshing drinks.', Icons.local_cafe_rounded),
                  _foodFeature(hi ? 'विशेष दावत और समूह भोजन' : 'Special Feasts & Group Meals', hi ? 'परिवार और आयोजनों के लिए भोजन।' : 'Food arrangements for families and events.', Icons.dinner_dining_rounded),
                ],
              );
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data();
                  final photo = (data['imageUrl'] as String? ?? '').trim();
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(10),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(width: 68, height: 68, color: Colors.white,
                          child: photo.startsWith('https://')
                            ? Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.restaurant))
                            : const Icon(Icons.restaurant, color: AppTheme.emerald)),
                      ),
                      title: Text(data['name'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${data['businessName'] ?? ''}\n₹${(data['price'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                      isThreeLine: true,
                      trailing: const Icon(Icons.verified_rounded, color: AppTheme.emerald),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    ));
  }

  Widget _foodServiceTile(BuildContext context, bool hi, String title, String english,
      String image, IconData icon) => Container(
    width: 142,
    margin: const EdgeInsets.only(right: 10),
    child: Material(
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF17211B) : const Color(0xFFFFFEFA),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => FoodCityAccessGate(child: CateringBookingScreen(
            serviceType: title, brand: 'food', foodOnly: true))),
        ),
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.gold, width: 1.1)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: Image.asset(image, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(child: Icon(icon, size: 40, color: AppTheme.emerald)))),
            Padding(padding: const EdgeInsets.all(7), child: Text(hi ? title : english,
              textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900))),
          ]),
        ),
      ),
    ),
  );

  Widget _foodCategory(String label, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.10), borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppTheme.gold.withOpacity(.45))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: const Color(0xFFFFD978), size: 15),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
    ]),
  );

  Widget _foodFeature(String title, String detail, IconData icon) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: AppTheme.gold.withOpacity(.18), child: Icon(icon, color: AppTheme.emerald)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(detail),
    ),
  );
}

class RestaurantPartnerScreen extends StatefulWidget {
  const RestaurantPartnerScreen({super.key});
  @override
  State<RestaurantPartnerScreen> createState() => _RestaurantPartnerScreenState();
}

class _RestaurantPartnerScreenState extends State<RestaurantPartnerScreen> {
  final _business = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _state = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _fssai = TextEditingController();
  bool _saving = false;
  String _type = 'restaurant';

  @override
  void dispose() {
    _business.dispose(); _owner.dispose(); _phone.dispose(); _state.dispose();
    _city.dispose(); _address.dispose(); _fssai.dispose(); super.dispose();
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      _message('पहले अपना सत्यापित अकाउंट खोलें।'); return;
    }
    if (_business.text.trim().length < 2 || _owner.text.trim().length < 2 ||
        !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_phone.text.trim()) ||
        _state.text.trim().isEmpty || _city.text.trim().isEmpty ||
        _address.text.trim().length < 8 ||
        !RegExp(r'^[0-9]{14}$').hasMatch(_fssai.text.trim())) {
      _message('सभी जानकारी सही भरें। FSSAI नंबर 14 अंकों का होना चाहिए।'); return;
    }
    setState(() => _saving = true);
    try {
      final ref = FirebaseFirestore.instance.collection('restaurantPartners').doc(user.uid);
      await ref.set({
        'ownerUid': user.uid,
        'businessName': _business.text.trim(),
        'ownerName': _owner.text.trim(),
        'phone': _phone.text.trim(),
        'state': _state.text.trim(),
        'city': _city.text.trim(),
        'address': _address.text.trim(),
        'fssaiNumber': _fssai.text.trim(),
        'businessType': _type,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _message('पंजीकरण जमा हो गया। एडमिन की मंजूरी के बाद प्रोडक्ट जोड़ सकेंगे।');
    } on FirebaseException catch (e) {
      _message(e.code == 'already-exists' ? 'आपका आवेदन पहले से जमा है।' : 'आवेदन जमा नहीं हुआ: ${e.code}');
    } catch (e) {
      _message('आवेदन जमा नहीं हुआ। कृपया दोबारा प्रयास करें।');
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _addProduct(String businessName, {String city = '', String state = ''}) async {
    final name = TextEditingController();
    final description = TextEditingController();
    final price = TextEditingController();
    final image = TextEditingController();
    String category = 'indian';
    final form = GlobalKey<FormState>();
    final yes = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: Text(serviceText(context, 'अपना प्रोडक्ट जोड़ें')),
        content: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(controller: name, decoration: InputDecoration(labelText: serviceText(context, 'डिश/प्रोडक्ट का नाम')),
            validator: (v) => v == null || v.trim().length < 2 ? 'नाम लिखें' : null),
          TextFormField(controller: description, maxLines: 3, decoration: InputDecoration(labelText: serviceText(context, 'विवरण'))),
          TextFormField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: serviceText(context, 'कीमत (₹)')),
            validator: (v) { final n = double.tryParse(v ?? ''); return n == null || !n.isFinite || n <= 0 ? 'सही कीमत लिखें' : null; }),
          TextFormField(controller: image, keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: serviceText(context, 'फोटो का HTTPS लिंक (वैकल्पिक)')),
            validator: (v) { final t=(v??'').trim(); if(t.isEmpty) return null; final u=Uri.tryParse(t); return u!=null && u.scheme=='https' && u.host.isNotEmpty ? null : 'HTTPS लिंक दें'; }),
          DropdownButtonFormField<String>(
            value: category, decoration: InputDecoration(labelText: serviceText(context, 'कैटेगरी')),
            items: [
              DropdownMenuItem(value:'breakfast',child:Text(serviceText(context, 'नाश्ता'))),
              DropdownMenuItem(value:'indian',child:Text(serviceText(context, 'भारतीय भोजन'))),
              DropdownMenuItem(value:'fast_food',child:Text(serviceText(context, 'फास्ट फूड'))),
              DropdownMenuItem(value:'chinese',child:Text(serviceText(context, 'चाइनीज'))),
              DropdownMenuItem(value:'south_indian',child:Text(serviceText(context, 'साउथ इंडियन'))),
              DropdownMenuItem(value:'snacks',child:Text(serviceText(context, 'स्नैक्स'))),
              DropdownMenuItem(value:'chaat_street_food',child:Text(serviceText(context, 'चाट'))),
              DropdownMenuItem(value:'paratha_kulcha',child:Text(serviceText(context, 'पराठा/कुलचा'))),
              DropdownMenuItem(value:'other',child:Text(serviceText(context, 'अन्य'))),
            ],
            onChanged: (v) => refresh(() => category = v ?? category)),
          const SizedBox(height: 8),
          Text(serviceText(context, 'केवल शाकाहारी प्रोडक्ट जोड़ें। हर नया प्रोडक्ट एडमिन की जाँच के बाद ही ग्राहकों को दिखेगा।'),
            style: TextStyle(fontSize: 12)),
        ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(serviceText(context, 'रद्द करें'))),
          ElevatedButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(dialogContext, true); },
            child: Text(serviceText(context, 'जाँच के लिए भेजें'))),
        ],
      )));
    if (yes == true) {
      try {
        final user = FirebaseAuth.instance.currentUser!;
        final ref = FirebaseFirestore.instance.collection('restaurantProducts').doc();
        await ref.set({
          'id': ref.id, 'ownerUid': user.uid, 'businessName': businessName,
          'city': city, 'state': state,
          'name': name.text.trim(), 'description': description.text.trim(),
          'categoryId': category, 'price': double.parse(price.text),
          'imageUrl': image.text.trim(), 'vegetarian': true,
          'status': 'pending', 'available': false,
          'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
        });
        _message('प्रोडक्ट एडमिन की जाँच के लिए भेज दिया गया।');
      } catch (e) { _message('प्रोडक्ट जमा नहीं हुआ: $e'); }
    }
    name.dispose(); description.dispose(); price.dispose(); image.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Scaffold(body: Center(child: Text(serviceText(context, 'पहले लॉगिन करें।'))));
    final ref = FirebaseFirestore.instance.collection('restaurantPartners').doc(user.uid);
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'विक्रेता पैनल')), actions: const [CustomerChatAction()]),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(serviceText(context, 'विक्रेता रिकॉर्ड नहीं खुला।')));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (!snapshot.data!.exists) return ListView(padding: const EdgeInsets.all(16), children: [
            Text(serviceText(context, 'रेस्टोरेंट/होटल पंजीकरण'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(serviceText(context, 'भारत में स्थित रेस्टोरेंट, होटल या फूड शॉप अपना अकाउंट आवेदन कर सकते हैं।')),
            const SizedBox(height: 12),
            TextField(controller: _business, decoration: InputDecoration(labelText: serviceText(context, 'होटल/रेस्टोरेंट का नाम'))),
            TextField(controller: _owner, decoration: InputDecoration(labelText: serviceText(context, 'मालिक का नाम'))),
            TextField(controller: _phone, keyboardType: TextInputType.phone, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)], decoration: InputDecoration(labelText: serviceText(context, 'भारतीय मोबाइल नंबर'))),
            DropdownButtonFormField<String>(value: _type, decoration: InputDecoration(labelText: serviceText(context, 'व्यवसाय का प्रकार')),
              items: [
                DropdownMenuItem(value:'restaurant',child:Text(serviceText(context, 'रेस्टोरेंट'))),
                DropdownMenuItem(value:'hotel',child:Text(serviceText(context, 'होटल'))),
                DropdownMenuItem(value:'cloud_kitchen',child:Text(serviceText(context, 'क्लाउड किचन'))),
                DropdownMenuItem(value:'food_shop',child:Text(serviceText(context, 'फूड शॉप'))),
              ], onChanged: (v) => setState(() => _type = v ?? _type)),
            TextField(controller: _state, decoration: InputDecoration(labelText: serviceText(context, 'राज्य'))),
            TextField(controller: _city, decoration: InputDecoration(labelText: serviceText(context, 'शहर/जिला'))),
            TextField(controller: _address, maxLines: 2, decoration: InputDecoration(labelText: serviceText(context, 'पूरा व्यावसायिक पता'))),
            TextField(controller: _fssai, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(14)], decoration: InputDecoration(labelText: serviceText(context, 'FSSAI लाइसेंस/रजिस्ट्रेशन नंबर'))),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _saving ? null : _submit, child: Text(serviceText(context, _saving ? 'जमा हो रहा है…' : 'पंजीकरण भेजें'))),
          ]);
          final data = snapshot.data!.data()!;
          final status = data['status'] as String? ?? 'pending';
          if (status != 'approved') return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(status == 'rejected' ? Icons.cancel_outlined : Icons.hourglass_top_rounded, size: 52, color: AppTheme.emerald),
              const SizedBox(height: 12),
              Text(serviceText(context, status == 'rejected' ? 'आवेदन अस्वीकृत' : status == 'paused' ? 'अकाउंट अस्थायी रूप से रोका गया' : 'आवेदन एडमिन की जाँच में है'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              Text((data['reviewNote'] as String?) ?? serviceText(context, 'मंजूरी मिलने के बाद आप अपने प्रोडक्ट जोड़ सकेंगे।'), textAlign: TextAlign.center),
            ]),
          ));
          return Column(children: [
            Card(margin: const EdgeInsets.all(12), child: ListTile(
              leading: const Icon(Icons.verified_user_rounded, color: AppTheme.emerald),
              title: Text(data['businessName'] as String? ?? ''),
              subtitle: Text(serviceText(context, 'पार्टनर अकाउंट मंजूर है')),
              trailing: const Icon(Icons.verified_rounded, color: AppTheme.emerald),
            )),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: SizedBox(width: double.infinity,
              child: ElevatedButton.icon(onPressed: () => _addProduct(data['businessName'] as String? ?? '', city: data['city'] as String? ?? '', state: data['state'] as String? ?? ''),
                icon: const Icon(Icons.add), label: Text(serviceText(context, 'अपना प्रोडक्ट जोड़ें'))))),
            Padding(padding: const EdgeInsets.all(12), child: Align(alignment: Alignment.centerLeft,
              child: Text(serviceText(context, 'आपके प्रोडक्ट और उनकी जाँच की स्थिति'), style: TextStyle(fontWeight: FontWeight.w900)))),
            Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('restaurantProducts').where('ownerUid', isEqualTo: user.uid).snapshots(),
              builder: (context, products) {
                if (!products.hasData) return const Center(child: CircularProgressIndicator());
                if (products.data!.docs.isEmpty) return Center(child: Text(serviceText(context, 'अभी कोई प्रोडक्ट नहीं जोड़ा गया।')));
                return ListView(children: products.data!.docs.map((doc) {
                  final p=doc.data(); final st=p['status'] as String? ?? 'pending';
                  return ListTile(title: Text(p['name'] as String? ?? ''),
                    subtitle: Text('₹${(p['price'] as num?)?.toStringAsFixed(2) ?? '0.00'} · ${serviceText(context, st == 'approved' ? 'मंजूर' : st == 'rejected' ? 'अस्वीकृत' : 'जाँच में')}'),
                    trailing: Icon(st == 'approved' ? Icons.check_circle : st == 'rejected' ? Icons.cancel : Icons.hourglass_top,
                      color: st == 'approved' ? AppTheme.emerald : AppTheme.gold));
                }).toList());
              },
            )),
          ]);
        },
      ),
    );
  }
}
