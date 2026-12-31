import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
class AdminOwnerManualScreen extends StatelessWidget {
  const AdminOwnerManualScreen({super.key});
  Widget _part(String title, String body, IconData icon) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon), const SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)))]),
      const SizedBox(height: 8), Text(body, style: const TextStyle(height: 1.45)),
    ])),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), const Expanded(child: Text('मेरे लिए मैन्युअल'))])),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      const Text('SEVA SANGAM Admin को आसान तरीके से चलाने की गाइड। Manual Setting में 9 मुख्य बॉक्स हैं; पुराने काम और स्क्रीन अपने अंदर सुरक्षित हैं।'),
      const SizedBox(height: 10),
      _part('1. Smart Chat Box — कमांड से काम', 'Admin Home पर चैट खोलें। सामान्य जानकारी के सवाल बिना PIN पूछें। सुरक्षित सीमित बदलाव के लिए PIN मोड, PIN और फोन की fingerprint/device जाँच आवश्यक है। Code या AI Provider बदलने जैसे काम का प्रस्ताव Draft बनेगा। Chat अपने-आप payment verify, booking confirm, customer delete या security नहीं बदल सकती।', Icons.chat_rounded),
      _part('2. Smart Draft Box — जरूरी मंजूरी', 'Code/नई सुविधा, AI Provider या मॉडल बदलने, अस्पष्ट प्रस्ताव और मालिक का निर्णय माँगने वाले काम यहाँ Draft के रूप में आएँगे। Draft पढ़ें, असर और जोखिम जाँचें। Accept से मंजूर बदलाव की प्रक्रिया शुरू होगी; Reject से प्रस्ताव अस्वीकार होगा; दूसरा विकल्प माँग सकते हैं। विवाह/सेवा Matching दूसरा टैब है, गाड़ी/कमरा/Catering Matching तीसरा टैब है। सरकारी स्कीम और नौकरी का Request बटन तथा उसकी स्थिति पहले टैब के ऊपर है।', Icons.inventory_2_rounded),
      _part('3. Smart Order Box — सभी ऑर्डर एक जगह', 'खाना, Catering, यात्रा, गाड़ी, कमरा और विशेष सेवा के ऑर्डर/बुकिंग यहाँ अलग आइकॉन और अलग यूनिक ID से दिखेंगे। ग्राहक विवरण, भुगतान प्रमाण, कोटेशन, प्रदाता, स्थिति और अंतिम मंजूरी यहीं जाँचें। Payment screenshot/UTR देखकर भुगतान का अंतिम निर्णय Admin करेगा।', Icons.receipt_long_rounded),
      _part('4. Manual Setting — 9 मुख्य बॉक्स', 'सेवा और संपर्क नियंत्रण के अंदर केंद्रीय संपर्क, सभी सेवाएँ ON/OFF और खाना शहर के तीनों पुराने हिस्से हैं। इसके अलावा Provider/Product मंजूरी, पेमेंट/QR, ग्राहक जानकारी, सदस्यता कार्ड, Admin सुरक्षा, AI Provider, ऐप अपडेट जाँचें और डायरी/मैन्युअल के अंदर Intelligent Diary, यह गाइड और Work Registry मिलेंगे।', Icons.tune_rounded),
      _part('5. AI Provider बदलना — सुरक्षित तरीका', 'अभी केवल Google Gemini जुड़ा है। Smart Chat Box में साफ कमांड लिखें कि किस नए AI Provider और मॉडल पर जाना है। AI/कोड बदलाव का प्रस्ताव Smart Draft Box में आएगा; बिना Draft Accept किए Provider नहीं बदलेगा। Draft में जिस Secret का नाम और उपयोग बताया जाए, नई API Key मालिक खुद GitHub Repository → Settings → Secrets and variables → Actions में डालेगा। Key कभी ऐप, Chat, Draft, screenshot या Diary में न लिखें। GitHub Secret से Deploy workflow उसे सुरक्षित Cloudflare Worker Secret में पहुँचाता है। नई सेवा तभी चालू मानें जब Deploy और AI Provider स्क्रीन की वास्तविक जाँच सफल हो।', Icons.auto_awesome_rounded),
      _part('95% Intelligent क्या करेगा?', 'जहाँ सुरक्षित अनुमति और तकनीकी व्यवस्था है, वहाँ जानकारी पढ़ना/समझना, अनुरोध वर्गीकृत करना, matching प्रस्ताव बनाना, स्थिति बताना, सुरक्षित allow-listed बदलाव लागू करना, परिणाम दोबारा जाँचना और हर प्रयास की डायरी लिखना। अभी सभी सात सेवाओं में 95% end-to-end automation चालू नहीं है; Diary में सफल/बाकी काम देखकर वास्तविक स्थिति मानें।', Icons.auto_awesome_rounded),
      _part('5% Admin को क्या करना है?', 'Admin पहचान और सुरक्षा संभालें; payment/UTR सत्यापित करें; जहाँ ग्राहक/दो पक्षों की सहमति या अंतिम व्यावसायिक निर्णय चाहिए वहाँ Accept/Reject करें; code और संवेदनशील Draft जाँचें; असफल/बाकी काम पर निर्णय लें।', Icons.admin_panel_settings_rounded),
      _part('कहाँ से क्या खोलें?', 'Admin Home के चार बड़े बटन: Smart Chat Box, Smart Draft Box, Smart Order Box और Manual Setting। Manual Setting → डायरी और मैन्युअल में Intelligent Diary, यह गाइड और Work Registry तीनों पूरे मिलेंगे।', Icons.map_outlined),
      _part('सुरक्षा नियम', 'Diary में केवल काम का विवरण और परिणाम आएगा। PIN, API Key, GitHub Token, Password, Authorization header या recovery code कभी दर्ज नहीं होगा। भारत में UPI और विदेश में PayPal का मौजूदा नियम कायम रहेगा।', Icons.shield_rounded),
    ]),
  );
}
