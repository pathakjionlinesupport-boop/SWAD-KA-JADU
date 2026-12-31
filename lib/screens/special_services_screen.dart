import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/device_location_service.dart';
import '../services/app_settings.dart';
import '../services/platform_record_metadata.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';
import '../utils/service_localization.dart';
import 'map_location_picker_screen.dart';
import 'service_provider_jobs_screen.dart';

const _workTypes = <String>[
  // Existing categories retained so older bookings and admin records stay compatible.
  'बढ़ई / फर्नीचर निर्माता', 'राजमिस्त्री', 'मजदूर / हेल्पर', 'पेंटर / पुताई',
  'इलेक्ट्रिशियन', 'प्लंबर', 'वेल्डर / लोहे का काम', 'टाइल्स / मार्बल मिस्त्री',
  'AC / फ्रिज मैकेनिक', 'RO / वाटर प्यूरिफायर मैकेनिक', 'सिक्योरिटी गार्ड',
  'गेटमैन / चौकीदार', 'ड्राइवर (कार)', 'ड्राइवर (कमर्शियल)', 'डिलीवरी ड्राइवर',
  'माली / गार्डनर', 'घर की सफाई कर्मचारी', 'ऑफिस / दुकान सफाई कर्मचारी',
  'घर में खाना बनाने वाला / कुक', 'हलवाई / कैटरिंग कुक', 'बर्तन साफ करने वाला',
  'कपड़े धोने / प्रेस करने वाला', 'घरेलू सहायक', 'बच्चों की देखभाल सहायक',
  'बुजुर्ग देखभाल सहायक', 'दर्जी / कपड़ा सिलाई', 'नाई / हेयर कटिंग',
  'ब्यूटी / मेकअप सेवा', 'मोची / जूता मरम्मत', 'कार / बाइक मैकेनिक',
  'पैकिंग / शिफ्टिंग मजदूर', 'लोडिंग / अनलोडिंग मजदूर', 'फर्नीचर पॉलिश',
  'कांच / एल्युमिनियम काम', 'छत / वॉटरप्रूफिंग', 'कीट नियंत्रण सेवा',
  'लिफ्ट / जनरेटर तकनीशियन', 'नेटवर्क / CCTV तकनीशियन', 'इवेंट / शादी स्टाफ',
  'पंडित / पुरोहित', 'अन्य कारीगर / सेवा प्रदाता',

  // घर, घरेलू सहायता और देखभाल
  'धोबी / लॉन्ड्री सेवा', 'कपड़े ड्राई क्लीनिंग', 'कपड़े फोल्ड / पैकिंग',
  'घरेलू आया', 'नवजात शिशु देखभाल', 'रोगी परिचर / केयरटेकर',
  'दिव्यांग सहायता कर्मी', 'घरेलू नर्सिंग सहायक', 'रसोई सहायक',
  'घर का चौकीदार', 'घरेलू ड्राइवर', 'घर बदलने में सहायता',

  // निर्माण, भवन और इंटीरियर
  'सिविल सुपरवाइजर', 'साइट इंजीनियर सहायक', 'सेंटरिंग / शटरिंग कारीगर',
  'बार बेंडर / सरिया कारीगर', 'कंक्रीट / मिक्सर ऑपरेटर', 'प्लास्टर कारीगर',
  'पुट्टी कारीगर', 'वॉलपेपर लगाने वाला', 'फ्लोरिंग कारीगर',
  'मार्बल पॉलिश कारीगर', 'ग्रेनाइट कारीगर', 'ग्लास फिटिंग कारीगर',
  'UPVC / एल्युमिनियम विंडो कारीगर', 'लोहे का गेट / ग्रिल कारीगर',
  'फॉल्स सीलिंग / POP कारीगर', 'कारपेट / पर्दे फिटिंग',
  'लकड़ी पॉलिश / वार्निश', 'दरवाजा / ताला फिटिंग',
  'सोलर पैनल इंस्टॉलर', 'इन्वर्टर / UPS तकनीशियन',
  'पानी की टंकी इंस्टॉलेशन', 'बोरवेल / सबमर्सिबल पंप तकनीशियन',

  // वाहन चालक और परिवहन
  'ड्राइवर (टैक्सी / कैब)', 'ड्राइवर (ऑटो रिक्शा)', 'ड्राइवर (ई-रिक्शा)',
  'ड्राइवर (बस)', 'ड्राइवर (ट्रक)', 'ड्राइवर (ट्रैक्टर)',
  'ड्राइवर (टेम्पो / पिकअप)', 'ड्राइवर (स्कूल वाहन)',
  'ड्राइवर (एम्बुलेंस)', 'फोर्कलिफ्ट ऑपरेटर', 'क्रेन ऑपरेटर',
  'JCB / अर्थमूवर ऑपरेटर', 'ट्रैक्टर / कृषि मशीन ऑपरेटर',
  'ट्रांसपोर्ट / मूवर्स हेल्पर',

  // वाहन मरम्मत और सर्विस
  'कार मैकेनिक', 'मोटरसाइकिल मैकेनिक', 'स्कूटर मैकेनिक',
  'मोपेड मैकेनिक', 'साइकिल मैकेनिक', 'ई-बाइक / इलेक्ट्रिक स्कूटर मैकेनिक',
  'ऑटो रिक्शा मैकेनिक', 'ट्रक / बस मैकेनिक', 'ट्रैक्टर मैकेनिक',
  'कार इलेक्ट्रिशियन', 'ऑटो AC मैकेनिक', 'डीजल पंप / इंजेक्टर मैकेनिक',
  'टायर पंचर / टायर रिपेयर', 'व्हील अलाइनमेंट / बैलेंसिंग',
  'बैटरी रिपेयर / बदलना', 'कार वॉश / डिटेलिंग',
  'वाहन डेंटिंग / पेंटिंग', 'कार सीट / अपहोल्स्ट्री कारीगर',

  // घरेलू उपकरण और डिजिटल तकनीक
  'वॉशिंग मशीन मैकेनिक', 'माइक्रोवेव मैकेनिक', 'कूलर मैकेनिक',
  'गीजर / वॉटर हीटर मैकेनिक', 'वाटर डिस्पेंसर मैकेनिक',
  'टीवी / LED मैकेनिक', 'मोबाइल फोन मैकेनिक', 'कंप्यूटर / लैपटॉप मैकेनिक',
  'प्रिंटर / फोटो कॉपी मशीन मैकेनिक', 'फोटो कॉपी / प्रिंटर ऑपरेटर',
  'इंटरनेट / Wi-Fi तकनीशियन', 'फाइबर ऑप्टिक तकनीशियन',
  'बायोमेट्रिक / एक्सेस कंट्रोल तकनीशियन', 'फायर अलार्म तकनीशियन',
  'फायर सेफ्टी उपकरण तकनीशियन', 'लिफ्ट ऑपरेटर / अटेंडेंट',
  'जनरेटर ऑपरेटर', 'मोटर / पंप मैकेनिक',

  // सफाई, सुरक्षा और सुविधा प्रबंधन
  'हाउसकीपिंग कर्मचारी', 'ऑफिस हाउसकीपिंग', 'होटल हाउसकीपिंग',
  'अस्पताल सफाई कर्मचारी', 'सोसायटी सफाई कर्मचारी',
  'सड़क सफाई कर्मचारी', 'नाली सफाई कर्मचारी',
  'कचरा संग्रह / सेग्रीगेशन कर्मचारी', 'टंकी सफाई कर्मचारी',
  'सेप्टिक टैंक सफाई सेवा', 'स्विमिंग पूल सफाई कर्मचारी',
  'पेस्ट कंट्रोल तकनीशियन', 'मच्छर नियंत्रण कर्मचारी',
  'सिक्योरिटी सुपरवाइजर', 'सोसायटी सुरक्षा गार्ड',
  'वेयरहाउस सुरक्षा गार्ड', 'इवेंट सुरक्षा गार्ड',
  'गेट पास / विजिटर डेस्क सहायक',

  // बागवानी, खेती और पशुपालन
  'गार्डन मेंटेनेंस कर्मचारी', 'लैंडस्केप / गार्डन डिजाइनर',
  'पेड़ छंटाई / ट्री प्रूनिंग', 'लॉन / घास कटाई कर्मचारी',
  'नर्सरी / पौधशाला कर्मचारी', 'फार्म / खेत मजदूर',
  'फसल कटाई कर्मचारी', 'बुवाई / रोपाई कर्मचारी',
  'सिंचाई / ड्रिप सिस्टम कर्मचारी', 'कृषि स्प्रे / खेत सहायक',
  'डेयरी फार्म कर्मचारी', 'पशुपालन सहायक',
  'गौशाला कर्मचारी', 'पशु देखभाल / पशु परिचर',
  'पोल्ट्री फार्म कर्मचारी', 'मछली पालन कर्मचारी',

  // होटल, भोजन और आयोजन
  'रेस्टोरेंट कुक', 'ढाबा कुक', 'चाइनीज फूड कुक',
  'दक्षिण भारतीय व्यंजन कुक', 'तंदूर कारीगर', 'बेकरी कर्मचारी',
  'मिठाई / नमकीन कारीगर', 'फूड सर्विस / वेटर',
  'बार / पेय सर्विस सहायक', 'होटल फ्रंट ऑफिस सहायक',
  'कैटरिंग सर्विस स्टाफ', 'फूड पैकिंग कर्मचारी',
  'टेंट हाउस कर्मचारी', 'मंडप / स्टेज डेकोरेटर',
  'फूल सजावट / फ्लोरिस्ट', 'लाइट / साउंड तकनीशियन',
  'DJ ऑपरेटर', 'फोटोग्राफर', 'वीडियोग्राफर',
  'इवेंट सेटअप / डिस्मेंटल हेल्पर',

  // गोदाम, दुकान, कार्यालय और डिलीवरी
  'वेयरहाउस कीपर', 'गोदाम पैकर', 'स्टॉक / इन्वेंटरी सहायक',
  'पिकर / पैकर', 'कुरियर डिलीवरी पार्टनर', 'ई-कॉमर्स डिलीवरी पार्टनर',
  'दुकान हेल्पर', 'सेल्समैन / सेल्सगर्ल', 'कैशियर',
  'स्टोर कीपर', 'बिलिंग ऑपरेटर', 'ऑफिस बॉय / ऑफिस अटेंडेंट',
  'रिसेप्शनिस्ट', 'डेटा एंट्री ऑपरेटर', 'कंप्यूटर ऑपरेटर',
  'डॉक्यूमेंट / प्रिंटिंग सहायक',

  // व्यक्तिगत सेवाएँ और अन्य कारीगरी
  'जूता पॉलिश / शू केयर', 'जूता सिलाई / रिपेयर',
  'चाबी बनाने वाला / लॉकस्मिथ', 'ताला रिपेयर तकनीशियन',
  'छाता रिपेयर कारीगर', 'बैग / सूटकेस रिपेयर',
  'घड़ी रिपेयर कारीगर', 'सिलाई मशीन मैकेनिक',
  'कढ़ाई / एम्ब्रॉयडरी कारीगर', 'बुनकर / वीविंग कारीगर',
  'मेहंदी आर्टिस्ट', 'मेकअप आर्टिस्ट', 'मालिश / मसाज थेरेपी सहायक',
  'फिटनेस ट्रेनर', 'योग प्रशिक्षक', 'ट्यूशन / होम ट्यूटर',
  'पुस्तकालय सहायक', 'क्लिनिक / लैब सहायक',
  'पैकिंग / हस्तशिल्प कारीगर',
];
Future<String?> _pickWorkType(BuildContext context, String selected) async {
  final search = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        final query = search.text.trim().toLowerCase();
        final filtered = _workTypes.where((item) => item.toLowerCase().contains(query)).toList();
        return AlertDialog(
          title: Text(serviceText(dialogContext, 'काम की कैटेगरी चुनें')),
          content: SizedBox(
            width: double.maxFinite,
            height: 440,
            child: Column(children: [
              TextField(
                controller: search,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: serviceText(dialogContext, 'काम खोजें — जैसे धोबी, माली, मैकेनिक'),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setDialogState(() {}),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text(serviceText(dialogContext, 'इस नाम से कोई काम नहीं मिला।')))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isSelected = item == selected;
                          return ListTile(
                            dense: true,
                            title: Text(serviceText(dialogContext, item)),
                            trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.green) : null,
                            selected: isSelected,
                            onTap: () => Navigator.pop(dialogContext, item),
                          );
                        },
                      ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('${filtered.length} ${serviceText(dialogContext, 'काम उपलब्ध')}', style: Theme.of(dialogContext).textTheme.bodySmall),
              ),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(serviceText(dialogContext, 'बंद करें')))],
        );
      },
    ),
  );
  search.dispose();
  return result;
}

const _panditWork = <String>[
  'शादी / विवाह संस्कार', 'सगाई / तिलक', 'मुंडन संस्कार', 'नामकरण संस्कार',
  'गृह प्रवेश / वास्तु पूजा', 'पूजा / हवन', 'सत्यनारायण कथा', 'भागवत कथा',
  'श्राद्ध / पितृ कर्म', 'जनेऊ / उपनयन संस्कार', 'दैनिक पूजा', 'अन्य धार्मिक कार्यक्रम',
];


class _ServiceFormIntro extends StatelessWidget {
  const _ServiceFormIntro({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? const [Color(0xFF164B37), Color(0xFF10291F)] : const [Color(0xFF0B4935), Color(0xFF167454)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.gold, width: 1.25),
        boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(dark ? .10 : .16), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.18), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: const Color(0xFFFFD978), size: 27)),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(serviceText(context, title), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(serviceText(context, subtitle), style: const TextStyle(color: Color(0xFFE7F2EB), fontSize: 12, height: 1.45)),
          const SizedBox(height: 9),
          Row(children: [
            Icon(Icons.verified_user_rounded, color: Color(0xFFFFD978), size: 14),
            SizedBox(width: 5),
            Text(serviceText(context, 'SEVA SANGAM • सुरक्षित अनुरोध प्रक्रिया'), style: TextStyle(color: Color(0xFFFFD978), fontSize: 10, fontWeight: FontWeight.w800)),
          ]),
        ])),
      ]),
    );
  }
}

class SpecialServicesScreen extends StatelessWidget {
  const SpecialServicesScreen({super.key, this.initialCategory});
  final String? initialCategory;

  static const _homeServices = <({String title, String category, IconData icon, Color color})>[
    (title: 'इलेक्ट्रिशियन', category: 'इलेक्ट्रिशियन', icon: Icons.electrical_services_rounded, color: Color(0xFFD99A18)),
    (title: 'प्लंबर', category: 'प्लंबर', icon: Icons.plumbing_rounded, color: Color(0xFF2876A5)),
    (title: 'बढ़ई और फर्नीचर', category: 'बढ़ई / फर्नीचर निर्माता', icon: Icons.chair_alt_rounded, color: Color(0xFF8A5A35)),
    (title: 'पेंटर और पुताई', category: 'पेंटर / पुताई', icon: Icons.format_paint_rounded, color: Color(0xFFB64A61)),
    (title: 'राजमिस्त्री', category: 'राजमिस्त्री', icon: Icons.foundation_rounded, color: Color(0xFF6B7280)),
    (title: 'AC और फ्रिज रिपेयर', category: 'AC / फ्रिज मैकेनिक', icon: Icons.ac_unit_rounded, color: Color(0xFF2876A5)),
    (title: 'RO और वाटर प्यूरिफायर', category: 'RO / वाटर प्यूरिफायर मैकेनिक', icon: Icons.water_drop_rounded, color: Color(0xFF16845B)),
    (title: 'घर की सफाई', category: 'घर की सफाई कर्मचारी', icon: Icons.cleaning_services_rounded, color: Color(0xFF16845B)),
    (title: 'घर के लिए कुक', category: 'घर में खाना बनाने वाला / कुक', icon: Icons.soup_kitchen_rounded, color: Color(0xFFB77919)),
    (title: 'कपड़े धुलाई / प्रेस', category: 'कपड़े धोने / प्रेस करने वाला', icon: Icons.local_laundry_service_rounded, color: Color(0xFF2876A5)),
    (title: 'माली और गार्डन', category: 'माली / गार्डनर', icon: Icons.yard_rounded, color: Color(0xFF16845B)),
    (title: 'कीट नियंत्रण', category: 'कीट नियंत्रण सेवा', icon: Icons.pest_control_rounded, color: Color(0xFFB64A61)),
    (title: 'शिफ्टिंग और पैकिंग', category: 'पैकिंग / शिफ्टिंग मजदूर', icon: Icons.inventory_2_rounded, color: Color(0xFF8A5A35)),
    (title: 'सिक्योरिटी गार्ड', category: 'सिक्योरिटी गार्ड', icon: Icons.security_rounded, color: Color(0xFF53657A)),
    (title: 'कार / बाइक मैकेनिक', category: 'कार / बाइक मैकेनिक', icon: Icons.car_repair_rounded, color: Color(0xFF53657A)),
    (title: 'दर्जी और सिलाई', category: 'दर्जी / कपड़ा सिलाई', icon: Icons.design_services_rounded, color: Color(0xFFB64A61)),
    (title: 'ब्यूटी और मेकअप', category: 'ब्यूटी / मेकअप सेवा', icon: Icons.face_retouching_natural_rounded, color: Color(0xFFB64A61)),
    (title: 'ड्राइवर सेवा', category: 'ड्राइवर (कार)', icon: Icons.directions_car_filled_rounded, color: Color(0xFF2876A5)),
    (title: 'ऑफिस / दुकान सफाई', category: 'ऑफिस / दुकान सफाई कर्मचारी', icon: Icons.store_mall_directory_rounded, color: Color(0xFF16845B)),
    (title: 'CCTV और नेटवर्क', category: 'नेटवर्क / CCTV तकनीशियन', icon: Icons.cable_rounded, color: Color(0xFF53657A)),
  ];

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    // _WorkBookingForm owns its Scaffold and AppBar. Wrapping it in a
    // second Scaffold duplicated the service title on the booking screen.
    if (initialCategory != null) {
      return _WorkBookingForm(initialCategory: initialCategory);
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'घर और दुकान की सेवाएँ')), actions: const [CustomerChatAction()]),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(14, 14, 14, 2), child: const ServiceBrandPoster(brand: 'ghar'))),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Text(serviceText(context, 'घर की जरूरी सेवाएँ'), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900,
                color: dark ? Colors.white : AppTheme.forest)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: 11, mainAxisSpacing: 11, childAspectRatio: 0.98,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final service = _homeServices[index];
                  return Material(
                    color: dark ? const Color(0xFF17211B) : const Color(0xFFFFFEFA),
                    borderRadius: BorderRadius.circular(17),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(17),
                      onTap: () => _open(context, _WorkBookingForm(initialCategory: service.category)),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(color: AppTheme.gold.withOpacity(dark ? .85 : .75), width: 1.2),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Container(width: 42, height: 42,
                            decoration: BoxDecoration(color: service.color.withOpacity(dark ? .25 : .13), borderRadius: BorderRadius.circular(13)),
                            child: Icon(service.icon, color: dark ? Colors.white : service.color, size: 26)),
                          const SizedBox(height: 7),
                          Text(serviceText(context, service.title), maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, height: 1.15, fontWeight: FontWeight.w900, color: dark ? Colors.white : AppTheme.forest)),
                          const SizedBox(height: 7),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: dark ? const Color(0xFF244B39) : const Color(0xFFE7F3EA), borderRadius: BorderRadius.circular(20)),
                            child: Text(serviceText(context, 'बुकिंग करें  ›'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900,
                              color: dark ? AppTheme.gold : AppTheme.emerald))),
                        ]),
                      ),
                    ),
                  );
                },
                childCount: _homeServices.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 24),
              child: Text(serviceText(context, 'सुरक्षा: आपकी निजी जानकारी सार्वजनिक सूची में नहीं दिखाई जाती। अनुरोध की जाँच के बाद ही संपर्क कराया जाएगा।'),
                textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.5,
                  color: dark ? Colors.white70 : AppTheme.muted)),
            ),
          ),
        ],
      ),
    );
  }

}

class PanditBookingScreen extends StatelessWidget {
  const PanditBookingScreen({super.key, this.initialWork});
  final String? initialWork;
  @override
  Widget build(BuildContext context) => _WorkBookingForm(panditOnly: true, initialWork: initialWork);
}

class MarriageIntroductionScreen extends StatelessWidget {
  const MarriageIntroductionScreen({super.key, this.initialGender});
  final String? initialGender;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'विवाह परिचय • वर-वधू पंजीकरण')), actions: const [CustomerChatAction()]),
    body: _MarriageProfileForm(initialGender: initialGender),
  );
}

class _WorkBookingForm extends StatefulWidget {
  const _WorkBookingForm({this.panditOnly = false, this.initialCategory, this.initialWork});
  final bool panditOnly;
  final String? initialCategory;
  final String? initialWork;
  @override State<_WorkBookingForm> createState() => _WorkBookingFormState();
}
class _WorkBookingFormState extends State<_WorkBookingForm> {
  final _name = TextEditingController(), _phone = TextEditingController(), _details = TextEditingController();
  String _category = _workTypes.first, _work = _panditWork.first;
  DeliveryLocation? _location;
  DateTime? _date;
  bool _saving = false;
  bool _termsAccepted = false;
  @override void initState() { super.initState(); _category = widget.initialCategory ?? _workTypes.first; _work = widget.initialWork ?? _panditWork.first; _loadProfile(); }
  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    String name = '', phone = '';
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
        name = (doc.data()?['name'] as String? ?? '').trim();
        phone = (doc.data()?['phone'] as String? ?? '').trim();
      } catch (_) {}
    }
    const storage = FlutterSecureStorage();
    if (name.isEmpty) name = (await storage.read(key: 'swad_customer_profile_name_v1') ?? '').trim();
    if (phone.isEmpty) phone = (await storage.read(key: 'swad_customer_profile_phone_v1') ?? '').trim();
    if (mounted) setState(() { _name.text = name; _phone.text = phone; });
  }
  @override void dispose() { _name.dispose(); _phone.dispose(); _details.dispose(); super.dispose(); }

  Future<void> _chooseMap() async {
    final picked = await Navigator.push<DeliveryLocation>(context, MaterialPageRoute(
      builder: (_) => MapLocationPickerScreen(initialLocation: _location, title: serviceText(context, 'काम की जगह चुनें'))));
    if (picked != null && mounted) setState(() => _location = picked);
  }
  Future<void> _gps() async {
    try { final p = await DeviceLocationService.current(); if (mounted) setState(() => _location = p); }
    catch (e) { if (mounted) _message(e is StateError ? e.message : 'GPS स्थान नहीं मिला।'); }
  }
  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, value))));
  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) { _message('सत्यापित ग्राहक लॉगिन जरूरी है।'); return; }
    if (_name.text.trim().isEmpty || !PlatformRecordMetadata.isValidPhone(_phone.text.trim(), AppSettings.instance.country.value) ||
        _location == null || _date == null || _details.text.trim().length < 5 || !_termsAccepted) {
      _message('नाम, सही मोबाइल, तारीख, काम का स्थान और काम का विवरण भरें।'); return;
    }
    setState(() => _saving = true);
    try {
      final cardSnapshot = await FirebaseFirestore.instance.collection('membershipCards').doc(user.uid).get();
      final cardData = cardSnapshot.data();
      final hasActiveClassic = cardSnapshot.exists && cardData?['tier'] == 'classic' && cardData?['status'] == 'active';
      final customerFeePercent = hasActiveClassic ? 0.0 : 20.0;
      final membershipCardId = hasActiveClassic ? (cardData?['cardId'] ?? '').toString() : '';
      final bookingRef = FirebaseFirestore.instance.collection('specialServiceBookings').doc();
      await bookingRef.set({
        ...PlatformRecordMetadata.current(recordId: bookingRef.id, serviceKey: widget.panditOnly ? 'sanskar_seva' : 'ghar_seva'),
        'uid': user.uid, 'customerEmail': user.email ?? '', 'customerName': _name.text.trim(),
        'customerPhone': _phone.text.trim(), 'serviceCategory': widget.panditOnly ? 'पंडित / पुरोहित' : _category,
        'workType': widget.panditOnly ? _work : _category, 'description': _details.text.trim(),
        'serviceAddress': _location!.address, 'serviceLatitude': _location!.latitude,
        'serviceLongitude': _location!.longitude, 'preferredDate': Timestamp.fromDate(_date!),
        'bookingStatus': 'pending', 'adminNotes': '', 'platformRole': 'facilitator_only',
        'membershipCardId': membershipCardId, 'customerFeePercent': customerFeePercent,
        'workerFeePercent': 0, 'jobAmount': 0, 'customerConfirmed': false,
        'workerConfirmed': false, 'feeStatus': 'not_due', 'termsAccepted': true,
        'termsVersion': 'service-facilitation-v1', 'termsAcceptedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) { _message('आपकी बुकिंग रिक्वेस्ट एडमिन के पास पहुँच गई है। उपयुक्त सेवा प्रदाता का मिलान प्रस्ताव तैयार किया जा रहा है; अंतिम पुष्टि एडमिन करेगा।'); Navigator.pop(context); }
    } catch (e) { if (mounted) _message('बुकिंग सेव नहीं हुई। इंटरनेट जाँचकर दोबारा प्रयास करें।'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, widget.panditOnly ? 'पंडित बुकिंग' : (widget.initialCategory ?? 'सेवा बुकिंग'))), actions: const [CustomerChatAction()]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      if (widget.panditOnly) const ServiceBrandPoster(brand: 'sanskar') else const ServiceBrandPoster(brand: 'ghar'),
      _ServiceFormIntro(icon: widget.panditOnly ? Icons.temple_hindu_rounded : Icons.handyman_rounded, title: widget.panditOnly ? 'धार्मिक सेवा बुकिंग' : 'अपनी जरूरत दर्ज करें', subtitle: 'जानकारी भरें, स्थान और तारीख चुनें। एडमिन अनुरोध की जाँच कर आगे संपर्क करेगा।'),
      Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF172B21) : const Color(0xFFEAF5ED), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.emerald.withOpacity(.35))), child: Row(children: [const Icon(Icons.verified_user_rounded, color: AppTheme.emerald), const SizedBox(width: 10), Expanded(child: Text(serviceText(context, 'बुकिंग रिक्वेस्ट भेजना मुफ्त है। काम पूरा होने पर सक्रिय Classic कार्ड वाले ग्राहक से 0% और बिना सक्रिय Classic कार्ड वाले ग्राहक से 20% प्लेटफॉर्म शुल्क लिया जाएगा।'), style: const TextStyle(fontWeight: FontWeight.w800, height: 1.4)))])),
      if (!widget.panditOnly) InkWell(
        onTap: () async {
          final picked = await _pickWorkType(context, _category);
          if (picked != null && mounted) setState(() => _category = picked);
        },
        child: InputDecorator(
          decoration: InputDecoration(labelText: serviceText(context, 'किस प्रकार का काम चाहिए?'), suffixIcon: const Icon(Icons.search_rounded)),
          child: Text(serviceText(context, _category), style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
      if (widget.panditOnly) DropdownButtonFormField<String>(value: _work, isExpanded: true,
        decoration: InputDecoration(labelText: serviceText(context, 'कौन-सा संस्कार / कार्यक्रम?')),
        items: _panditWork.map((v) => DropdownMenuItem(value: v, child: Text(serviceText(context, v)))).toList(),
        onChanged: (v) { if (v != null) setState(() => _work = v); }),
      _ServiceFormSection(title: serviceText(context, 'आपकी संपर्क जानकारी'), icon: Icons.person_outline_rounded, children: [
        TextField(controller: _name, decoration: InputDecoration(labelText: serviceText(context, 'आपका नाम'))),
        const SizedBox(height: 10),
        TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: serviceText(context, 'मोबाइल नंबर'))),
      ]),
      _ServiceFormSection(title: serviceText(context, 'काम का विवरण'), icon: Icons.assignment_outlined, children: [
        TextField(controller: _details, minLines: 3, maxLines: 5, decoration: InputDecoration(labelText: serviceText(context, 'काम का पूरा विवरण / जरूरत'))),
      ]),
      _ServiceFormSection(title: serviceText(context, 'तारीख और सेवा स्थान'), icon: Icons.location_on_outlined, children: [
        OutlinedButton.icon(onPressed: () async {
          final now = DateTime.now();
          final d = await showDatePicker(context: context, firstDate: DateTime(now.year, now.month, now.day),
            lastDate: DateTime(now.year + 2), initialDate: _date ?? now.add(const Duration(days: 2)));
          if (d != null && mounted) setState(() => _date = d);
        }, icon: const Icon(Icons.calendar_month), label: Text(serviceText(context, _date == null ? 'काम की तारीख चुनें' : 'तारीख') + (_date == null ? '' : ': ${_date!.day}/${_date!.month}/${_date!.year}'))),
        Text(_location?.address ?? serviceText(context, 'काम की जगह अभी नहीं चुनी गई।'), style: const TextStyle(fontSize: 12)),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(onPressed: _gps, icon: const Icon(Icons.my_location), label: Text(serviceText(context, 'GPS से जगह लें'))),
          OutlinedButton.icon(onPressed: _chooseMap, icon: const Icon(Icons.map_outlined), label: Text(serviceText(context, 'नक्शे पर चुनें'))),
        ]),
      ]),
      _ServiceFormSection(title: serviceText(context, 'सेवा की शर्तें'), icon: Icons.info_outline_rounded, children: [
        Text(serviceText(context, 'SEVA SANGAM केवल ग्राहक और स्वतंत्र सेवा प्रदाता के बीच संपर्क/बुकिंग का माध्यम है। सेवा प्रदाता हमारा कर्मचारी या एजेंट नहीं है। काम की गुणवत्ता, समय, मजदूरी, व्यवहार और सुरक्षा की शर्तें दोनों पक्ष आपस में तय करेंगे। हम काम या परिणाम की गारंटी नहीं देते। यह शर्त कानून के तहत लागू अनिवार्य अधिकारों/जिम्मेदारियों को समाप्त नहीं करती।'), style: TextStyle(fontSize: 12, height: 1.45)),
      ]),
      _ServiceFormSection(title: serviceText(context, 'शुल्क और सहमति'), icon: Icons.verified_user_rounded, children: [
        Text(serviceText(context, 'बुकिंग रिक्वेस्ट भेजना मुफ्त है। सक्रिय Classic कार्ड पर ग्राहक शुल्क 0% रहेगा; बिना सक्रिय Classic कार्ड के काम पूरा होने पर ग्राहक शुल्क 20% होगा। मजदूरी और काम की शर्तें ग्राहक व स्वतंत्र सेवा प्रदाता आपस में तय करेंगे।'), style: TextStyle(fontSize: 12, height: 1.45)),
        CheckboxListTile(value: _termsAccepted, onChanged: (v) => setState(() => _termsAccepted = v ?? false), contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, title: Text(serviceText(context, 'मैंने शर्तें पढ़ ली हैं और स्वीकार करता/करती हूँ।'))),
      ]),
      FilledButton.icon(onPressed: _saving ? null : _submit, icon: const Icon(Icons.send_rounded),
        label: Text(serviceText(context, _saving ? 'भेज रहे हैं…' : 'बुकिंग रिक्वेस्ट भेजें'))),
    ]),
  );
}

class WorkerRegistrationScreen extends StatelessWidget {
  const WorkerRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) => const _WorkerRegistrationForm();
}

class _WorkerRegistrationForm extends StatefulWidget {
  const _WorkerRegistrationForm();
  @override State<_WorkerRegistrationForm> createState() => _WorkerRegistrationFormState();
}
class _WorkerRegistrationFormState extends State<_WorkerRegistrationForm> {
  final _name = TextEditingController(), _phone = TextEditingController(), _area = TextEditingController(),
    _experience = TextEditingController(), _skills = TextEditingController(), _rate = TextEditingController();
  String _category = _workTypes.first;
  bool _saving = false;
  bool _termsAccepted = false;
  @override void initState() { super.initState(); _loadProfile(); }
  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
      final d = doc.data() ?? {};
      if (mounted) setState(() { _name.text = (d['name'] ?? '').toString(); _phone.text = (d['phone'] ?? '').toString(); });
    } catch (_) {}
  }
  @override void dispose() { for (final c in [_name,_phone,_area,_experience,_skills,_rate]) { c.dispose(); } super.dispose(); }
  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    final years = int.tryParse(_experience.text.trim());
    if (user == null || user.emailVerified != true) { _msg('सत्यापित ग्राहक लॉगिन जरूरी है।'); return; }
    if (_name.text.trim().isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_phone.text.trim()) ||
      _area.text.trim().length < 2 || years == null || years < 0 || years > 60 || _skills.text.trim().length < 3 || !_termsAccepted) {
      _msg('नाम, मोबाइल, कार्यक्षेत्र, अनुभव और हुनर की जानकारी भरें।'); return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('serviceWorkers').add({
        'uid': user.uid, 'customerName': _name.text.trim(), 'phone': _phone.text.trim(),
        'email': user.email ?? '', 'category': _category, 'skills': _skills.text.trim(),
        'experienceYears': years, 'serviceArea': _area.text.trim(), 'expectedRate': _rate.text.trim(),
        'status': 'pending', 'adminNotes': '', 'termsAccepted': true, 'termsVersion': 'service-facilitation-v1', 'termsAcceptedAt': FieldValue.serverTimestamp(), 'platformRole': 'independent_provider', 'performanceRecord': 'new', 'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) { _msg('पंजीकरण एडमिन जाँच के लिए भेज दिया गया है। मंजूरी के बाद ही प्रोफाइल सक्रिय होगी।'); Navigator.pop(context); }
    } catch (_) { if (mounted) _msg('पंजीकरण सेव नहीं हुआ। कृपया दोबारा प्रयास करें।'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  void _msg(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, s))));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'कारीगर रजिस्ट्रेशन')), actions: const [CustomerChatAction()]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const ServiceBrandPoster(brand: 'rozgar'),
      const RozgarJobPosterSlider(),
      const _ServiceFormIntro(icon: Icons.engineering_rounded, title: 'सेवा प्रदाता प्रोफाइल', subtitle: 'अपना मुख्य हुनर, अनुभव और कार्यक्षेत्र दर्ज करें। स्वीकृति के बाद योग्य काम आपके निजी स्क्रीन पर दिखेंगे।'),
      _ServiceFormSection(title: 'मुख्य सेवा और कौशल', icon: Icons.handyman_outlined, children: [
        InkWell(
          onTap: () async {
            final picked = await _pickWorkType(context, _category);
            if (picked != null && mounted) setState(() => _category = picked);
          },
          child: InputDecorator(
            decoration: InputDecoration(labelText: serviceText(context, 'आपका मुख्य काम'), suffixIcon: const Icon(Icons.search_rounded)),
            child: Text(serviceText(context, _category), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 10),
        TextField(controller: _skills, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: serviceText(context, 'कौन-कौन सा काम आता है?'))),
      ]),
      _ServiceFormSection(title: 'व्यक्तिगत और अनुभव विवरण', icon: Icons.badge_outlined, children: [
        TextField(controller: _name, decoration: InputDecoration(labelText: serviceText(context, 'पूरा नाम'))),
        const SizedBox(height: 10),
        TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: serviceText(context, 'मोबाइल नंबर'))),
        const SizedBox(height: 10),
        TextField(controller: _experience, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: serviceText(context, 'अनुभव (वर्ष)'))),
        const SizedBox(height: 10),
        TextField(controller: _area, decoration: InputDecoration(labelText: serviceText(context, 'किस इलाके में काम करेंगे?'))),
        const SizedBox(height: 10),
        TextField(controller: _rate, decoration: InputDecoration(labelText: serviceText(context, 'मजदूरी / फीस (वैकल्पिक)'))),
      ]),
      _ServiceFormSection(title: 'मुफ्त पंजीकरण और सहमति', icon: Icons.verified_user_outlined, children: [
        Text(serviceText(context, 'पंजीकरण पूरी तरह मुफ्त है। स्वीकृति के बाद आपकी प्रोफाइल योग्य काम के लिए देखी जा सकेगी। काम, मजदूरी और समय की शर्तें ग्राहक से सीधे तय होंगी। SWAD KA JADU केवल संपर्क माध्यम है, नियोक्ता नहीं; काम या कमाई की गारंटी नहीं देता।'), style: TextStyle(fontSize: 12, height: 1.45)),
        CheckboxListTile(value: _termsAccepted, onChanged: (v) => setState(() => _termsAccepted = v ?? false), contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, title: Text(serviceText(context, 'मैं स्वतंत्र सेवा प्रदाता के रूप में पंजीकरण और शर्तें स्वीकार करता/करती हूँ।'))),
      ]),
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ServiceProviderJobsScreen()),
        ),
        icon: const Icon(Icons.assignment_turned_in_rounded),
        label: Text(serviceText(context, 'मेरे असाइन किए गए काम')),
      ),
      const SizedBox(height: 8),
      FilledButton(onPressed: _saving ? null : _submit, child: Text(serviceText(context, _saving ? 'सेव हो रहा है…' : 'रजिस्ट्रेशन भेजें'))),
    ]),
  );
}

class _MarriageProfileForm extends StatefulWidget {
  const _MarriageProfileForm({this.initialGender});
  final String? initialGender;
  @override State<_MarriageProfileForm> createState() => _MarriageProfileFormState();
}
class _MarriageProfileFormState extends State<_MarriageProfileForm> {
  final _name = TextEditingController(), _phone = TextEditingController(), _age = TextEditingController(),
    _education = TextEditingController(), _profession = TextEditingController(), _city = TextEditingController(), _about = TextEditingController();
  late String _gender = widget.initialGender ?? 'वर';
  bool _saving = false;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final d = (await FirebaseFirestore.instance.collection('customers').doc(u.uid).get()).data() ?? {};
      if (mounted) setState(() { _name.text = (d['name'] ?? '').toString(); _phone.text = (d['phone'] ?? '').toString(); });
    } catch (_) {}
  }
  @override void dispose() { for (final c in [_name,_phone,_age,_education,_profession,_city,_about]) { c.dispose(); } super.dispose(); }
  Future<void> _submit() async {
    final u = FirebaseAuth.instance.currentUser;
    final age = int.tryParse(_age.text.trim());
    if (u == null || u.emailVerified != true) { _msg('सत्यापित ग्राहक लॉगिन जरूरी है।'); return; }
    if (_name.text.trim().isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_phone.text.trim()) ||
      age == null || age < 18 || age > 90 || _education.text.trim().isEmpty || _profession.text.trim().isEmpty || _city.text.trim().isEmpty) {
      _msg('नाम, मोबाइल, 18 वर्ष या अधिक आयु, शिक्षा, पेशा और शहर भरें।'); return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('marriageProfiles').add({
        'uid': u.uid, 'name': _name.text.trim(), 'phone': _phone.text.trim(), 'email': u.email ?? '',
        'profileType': _gender, 'age': age, 'education': _education.text.trim(), 'profession': _profession.text.trim(),
        'city': _city.text.trim(), 'about': _about.text.trim(), 'status': 'pending',
        'adminNotes': '', 'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) { _msg('विवाह परिचय सुरक्षित रूप से जमा हो गया है। एडमिन जाँच के बाद आपसे संपर्क करेगा।'); Navigator.pop(context); }
    } catch (_) { if (mounted) _msg('विवाह परिचय सेव नहीं हुआ। कृपया दोबारा प्रयास करें।'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  void _msg(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'विवाह परिचय पंजीकरण'))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const ServiceBrandPoster(brand: 'vivah'),
      const _ServiceFormIntro(icon: Icons.favorite_rounded, title: 'निजी विवाह परिचय', subtitle: 'अपनी प्रोफाइल सावधानी से भरें। जानकारी निजी रहेगी और एडमिन की जाँच के बाद ही आगे की प्रक्रिया होगी।'),
      Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF172B21) : const Color(0xFFEAF5ED), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.emerald.withOpacity(.35))), child: Row(children: [const Icon(Icons.favorite_border_rounded, color: AppTheme.emerald), const SizedBox(width: 10), Expanded(child: Text(serviceText(context, 'विवाह परिचय बनाना और जमा करना अभी पूरी तरह मुफ्त है। कोई 20% शुल्क नहीं।'), style: const TextStyle(fontWeight: FontWeight.w800, height: 1.4)))])),
      _ServiceFormSection(title: 'परिचय का प्रकार', icon: Icons.people_alt_outlined, children: [
        Text(serviceText(context, 'यह निजी परिचय है। आपकी व्यक्तिगत जानकारी दूसरे ग्राहकों को नहीं दिखाई जाएगी.'), style: TextStyle(fontSize: 12)),
        DropdownButtonFormField<String>(value: _gender, decoration: InputDecoration(labelText: serviceText(context, 'आप किसका परिचय दर्ज कर रहे हैं?')),
          items: [DropdownMenuItem(value: 'वर', child: Text(serviceText(context, 'वर / Groom'))), DropdownMenuItem(value: 'वधू', child: Text(serviceText(context, 'वधू / Bride')))],
          onChanged: (v) { if (v != null) setState(() => _gender = v); }),
      ]),
      _ServiceFormSection(title: 'व्यक्तिगत जानकारी', icon: Icons.person_outline_rounded, children: [
        TextField(controller: _name, decoration: InputDecoration(labelText: serviceText(context, 'पूरा नाम'))),
        const SizedBox(height: 10),
        TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: serviceText(context, 'संपर्क मोबाइल'))),
        const SizedBox(height: 10),
        TextField(controller: _age, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: serviceText(context, 'आयु (18 वर्ष या अधिक)'))),
      ]),
      _ServiceFormSection(title: 'शिक्षा, पेशा और निवास', icon: Icons.school_outlined, children: [
        TextField(controller: _education, decoration: InputDecoration(labelText: serviceText(context, 'शिक्षा'))),
        const SizedBox(height: 10),
        TextField(controller: _profession, decoration: InputDecoration(labelText: serviceText(context, 'पेशा / कार्य'))),
        const SizedBox(height: 10),
        TextField(controller: _city, decoration: InputDecoration(labelText: serviceText(context, 'शहर / निवास क्षेत्र'))),
        const SizedBox(height: 10),
        TextField(controller: _about, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: serviceText(context, 'परिवार / परिचय (वैकल्पिक)'))),
      ]),
      const SizedBox(height: 14),
      FilledButton(onPressed: _saving ? null : _submit, child: Text(serviceText(context, _saving ? 'जमा हो रहा है…' : 'निजी परिचय जमा करें'))),
    ]),
  );
}


class _ServiceFormSection extends StatelessWidget {
  const _ServiceFormSection({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity, margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: dark ? const Color(0xFF17211B) : const Color(0xFFFFFEFA),
        borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.gold.withOpacity(dark ? .55 : .35))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(icon, color: dark ? AppTheme.gold : AppTheme.emerald, size: 20),
          const SizedBox(width: 9),
          Expanded(child: Text(serviceText(context, title), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900,
            color: dark ? Colors.white : AppTheme.forest))),
        ]),
        const SizedBox(height: 13),
        ...children,
      ]),
    );
  }
}
