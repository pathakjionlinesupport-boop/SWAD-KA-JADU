import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../utils/service_localization.dart';
import '../widgets/service_brand_poster.dart';

class CustomerContactScreen extends StatelessWidget {
  const CustomerContactScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'लिंक अभी नहीं खुल सका।'))));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'लिंक अभी नहीं खुल सका।'))));
    }
  }

  Widget _item(BuildContext context, String title, String value, IconData icon, String url) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      leading: Container(width: 42,height: 42,decoration: BoxDecoration(color: AppTheme.emerald.withOpacity(.12),borderRadius: BorderRadius.circular(13)),child: Icon(icon,color: AppTheme.emerald)),
      title: Text(title,style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(value,maxLines: 1,overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.open_in_new_rounded),
      onTap: () => _open(context,url),
    ));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'संपर्क एवं सोशल मीडिया'))),
    body: StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
      stream: FirebaseFirestore.instance.doc('contactSettings/current').snapshots(),
      builder: (context,snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child:CircularProgressIndicator());
        final d = snapshot.data?.data() ?? <String,dynamic>{};
        final title = serviceText(context, (d['title'] ?? 'हमसे संपर्क करें').toString());
        final message = serviceText(context, (d['message'] ?? 'हम आपकी सहायता के लिए उपलब्ध हैं।').toString());
        final items = <Widget>[];
        void add(String key,String label,IconData icon,String scheme) {
          final value = (d[key] ?? '').toString().trim();
          if (d['show'+key[0].toUpperCase()+key.substring(1)] == true && value.isNotEmpty) {
            var url = value;
            if (scheme == 'tel') url = 'tel:$value';
            if (scheme == 'mailto') url = 'mailto:$value';
            if (scheme == 'whatsapp') url = 'https://wa.me/${value.replaceAll(RegExp(r'[^0-9]'), '')}';
            items.add(_item(context,label,value,icon,url));
          }
        }
        add('phone','फोन',Icons.call_rounded,'tel');
        add('whatsapp','WhatsApp',Icons.chat_rounded,'whatsapp');
        add('email','ईमेल',Icons.email_rounded,'mailto');
        add('website','वेबसाइट',Icons.language_rounded,'');
        add('facebook','Facebook',Icons.public_rounded,'');
        add('instagram','Instagram',Icons.camera_alt_rounded,'');
        add('youtube','YouTube',Icons.play_circle_fill_rounded,'');
        add('telegram','Telegram',Icons.send_rounded,'');
        add('other','अन्य लिंक',Icons.link_rounded,'');
        return ListView(padding: const EdgeInsets.all(16),children: [
          const ServiceBrandPoster(brand: 'seva'),
          Container(padding: const EdgeInsets.all(18),decoration: BoxDecoration(
            gradient: const LinearGradient(colors:[AppTheme.forest,AppTheme.emerald]),
            borderRadius: BorderRadius.circular(18),border: Border.all(color:AppTheme.gold)),
            child: Column(children:[
              const Icon(Icons.handshake_rounded,color:AppTheme.gold,size:36),
              const SizedBox(height:8),
              Text(title,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900)),
              const SizedBox(height:6),
              Text(message,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70,height:1.4)),
            ])),
          const SizedBox(height:14),
          if (items.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(serviceText(context, 'संपर्क जानकारी जल्द उपलब्ध होगी।'), textAlign: TextAlign.center)),
          ...items,
        ]);
      },
    ),
  );
}
