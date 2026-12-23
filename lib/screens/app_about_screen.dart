import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';

class AppAboutScreen extends StatelessWidget {
  const AppAboutScreen({super.key});

  Future<void> _open(BuildContext context, String url, bool hi) async {
    final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(hi ? 'यह पेज अभी नहीं खुल सका।' : 'This page could not be opened.')),
      );
    }
  }

  Widget _section(BuildContext context, {required IconData icon, required String title, required String description}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(color: AppTheme.emerald.withOpacity(.12), borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: AppTheme.emerald),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
            const SizedBox(height: 5),
            Text(description, style: TextStyle(height: 1.45, fontSize: 12, color: AppTheme.adaptiveTextColor(dark ? Colors.white70 : AppTheme.muted))),
          ])),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'ऐप के बारे में' : 'About the app')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.gold, width: 1.2),
            ),
            child: Column(children: [
              BrandEmblem(size: 62),
              const SizedBox(height: 10),
              const Text('SWAD KA JADU', textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: .7)),
              const SizedBox(height: 5),
              Text(hi ? 'स्वाद • सेवा • सुविधा • भरोसा' : 'FOOD • SERVICES • CONVENIENCE • COMMUNITY',
                textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800, fontSize: 12)),
              const SizedBox(height: 12),
              Text(
                hi
                  ? 'हरिद्वार से शुरू हुई एक ऐसी डिजिटल सेवा, जो भारत भर के लोगों को भोजन, खानपान, स्थानीय सेवाओं और उपयोगी परिचयों से जोड़ने का प्रयास करती है।'
                  : 'A digital service that began in Haridwar, connecting people across India with food, catering, skilled services and meaningful introductions.',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, height: 1.5, fontSize: 13)),
            ]),
          ),
          const SizedBox(height: 20),
          Text(hi ? 'हम क्या-क्या उपलब्ध कराते हैं' : 'What you can find here',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
          const SizedBox(height: 10),
          _section(context, icon: Icons.restaurant_menu_rounded,
            title: hi ? 'शुद्ध शाकाहारी भोजन एवं उत्पाद' : 'Pure vegetarian food and products',
            description: hi
              ? 'नाश्ता, चाट एवं स्ट्रीट फूड, चाइनीज, फास्ट फूड, भारतीय भोजन, पराठा-कुलचा, स्नैक्स, साउथ इंडियन, मिठाई, पेय पदार्थ, चावल, थाली और उपलब्ध अन्य मेन्यू आइटम। ग्राहक फोटो, विवरण, कीमत और ऑफर देखकर कार्ट से ऑर्डर कर सकते हैं।'
              : 'Breakfast, chaat and street food, Chinese, fast food, Indian meals, paratha and kulcha, snacks, South Indian dishes, sweets, beverages, rice, thalis and other listed menu items. Browse photos, descriptions, prices and offers, then order through the cart.'),
          _section(context, icon: Icons.room_service_rounded,
            title: hi ? 'कैटरिंग एवं सामूहिक भोजन' : 'Catering and group dining',
            description: hi
              ? 'टिफिन, छोटे-बड़े समारोह, विवाह, वर्षगाँठ, पार्टी, धार्मिक आयोजन, भंडारा/लंगर और अन्य कार्यक्रमों के लिए मेन्यू एवं कैटरिंग अनुरोध। कार्यक्रम का स्थान नक्शे पर चुना जा सकता है।'
              : 'Tiffin, family functions, weddings, anniversaries, parties, religious events, bhandara/langar and other gatherings. Choose an event location on the map and submit a catering enquiry.'),
          _section(context, icon: Icons.handyman_rounded,
            title: hi ? 'काम दिलाने और काम पाने का प्लेटफॉर्म' : 'Work and skilled-services marketplace',
            description: hi
              ? 'ग्राहक काम की जरूरत दर्ज कर सकते हैं और स्वतंत्र कारीगर/सेवा प्रदाता अपना पंजीकरण कर सकते हैं। उपलब्ध श्रेणियों में बढ़ई, राजमिस्त्री, मजदूर, पेंटर, इलेक्ट्रिशियन, प्लंबर, वेल्डर, मैकेनिक, ड्राइवर, सफाई, घरेलू सहायता, कुक, दर्जी, तकनीशियन और अन्य काम शामिल हैं।'
              : 'Customers can post work requirements and independent workers can register. Categories include carpenters, masons, helpers, painters, electricians, plumbers, welders, mechanics, drivers, cleaning, domestic help, cooks, tailors, technicians and more.'),
          _section(context, icon: Icons.temple_hindu_rounded,
            title: hi ? 'पंडित एवं धार्मिक सेवाएँ' : 'Pandit and religious services',
            description: hi
              ? 'पूजा-पाठ, धार्मिक अनुष्ठान और उपलब्ध पंडित सेवाओं के लिए अलग बुकिंग सुविधा।'
              : 'A dedicated booking facility for available pandit services, puja and religious ceremonies.'),
          _section(context, icon: Icons.favorite_rounded,
            title: hi ? 'विवाह परिचय सेवा' : 'Marriage introductions',
            description: hi
              ? 'विवाह हेतु इच्छुक वर-वधू अपनी अलग प्रोफाइल दर्ज कर सकते हैं। परिचय और प्रोफाइल की समीक्षा निर्धारित प्रक्रिया के अनुसार की जाती है।'
              : 'People seeking marriage introductions can create separate profiles for review through the applicable process.'),
          _section(context, icon: Icons.receipt_long_rounded,
            title: hi ? 'ऑर्डर, बुकिंग और सहायता' : 'Orders, bookings and support',
            description: hi
              ? 'ऑर्डर की स्थिति, बुकिंग अपडेट, ग्राहक प्रोफाइल, उपलब्ध लाभ, भुगतान संदर्भ और ग्राहक सहायता से जुड़ी सुविधाएँ।'
              : 'Features for order status, booking updates, customer profiles, available rewards, payment references and customer support.'),
          const SizedBox(height: 8),
          Text(hi ? 'जरूरी जानकारी एवं दस्तावेज़' : 'Important information and documents',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
          const SizedBox(height: 5),
          Text(hi
            ? 'ऐप से संबंधित नीतियाँ और उपयोगकर्ता अनुरोध यहाँ उपलब्ध रहेंगे। किसी लाइसेंस या पंजीकरण का विवरण तभी दिखाया जाएगा जब उसका वास्तविक और सत्यापित प्रमाण उपलब्ध हो।'
            : 'App policies and user requests are available here. Licence or registration details will be displayed only when genuine, verified documents are available.',
            style: TextStyle(fontSize: 12, height: 1.45, color: AppTheme.adaptiveTextColor(AppTheme.muted))),
          const SizedBox(height: 10),
          Card(child: Column(children: [
            ListTile(leading: const Icon(Icons.privacy_tip_outlined, color: AppTheme.emerald),
              title: Text(hi ? 'गोपनीयता नीति' : 'Privacy Policy'),
              subtitle: Text(hi ? 'डेटा का उपयोग, संग्रह और सुरक्षा' : 'Data collection, use and protection'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _open(context, 'https://swad-ka-jadu.web.app/privacy-policy.html', hi)),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.description_outlined, color: AppTheme.emerald),
              title: Text(hi ? 'सेवा उपयोग की शर्तें' : 'Terms of Service'),
              subtitle: Text(hi ? 'ऐप और सेवाओं के उपयोग के नियम' : 'Rules for using the app and services'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _open(context, 'https://swad-ka-jadu.web.app/terms-of-service.html', hi)),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.delete_outline_rounded, color: AppTheme.emerald),
              title: Text(hi ? 'खाता और डेटा हटाने का अनुरोध' : 'Account and data deletion'),
              subtitle: Text(hi ? 'खाता हटाने की प्रक्रिया और अनुरोध' : 'How to request account deletion'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _open(context, 'https://swad-ka-jadu.web.app/delete-account.html', hi)),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.support_agent_rounded, color: AppTheme.emerald),
              title: Text(hi ? 'संपर्क एवं ग्राहक सहायता' : 'Contact and customer support'),
              subtitle: const Text('swadkajaaduindia@gmail.com'),
              trailing: const Icon(Icons.mail_outline_rounded),
              onTap: () => _open(context, 'mailto:swadkajaaduindia@gmail.com', hi)),
          ])),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
            child: Text(hi
              ? 'सेवाओं की उपलब्धता शहर, पिनकोड, सेवा-श्रेणी और स्थानीय प्रदाताओं के अनुसार अलग हो सकती है। ऐप में दिखाई गई वर्तमान उपलब्धता और विवरण को देखें।'
              : 'Service availability may vary by city, PIN code, category and local providers. Please check the current availability and details shown in the app.',
              style: TextStyle(fontSize: 12, height: 1.45, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
          ),
          const SizedBox(height: 14),
          Text(hi ? 'SWAD KA JADU • भारत भर में सेवाओं से जुड़ने का एक मंच' : 'SWAD KA JADU • A platform connecting services across India',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.muted))),
        ],
      ),
    );
  }
}
