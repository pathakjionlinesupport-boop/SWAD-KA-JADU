import 'service_payment_screen.dart';
import '../utils/service_localization.dart';
import 'service_receipt_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';

class CustomerBookingStatusScreen extends StatelessWidget {
  const CustomerBookingStatusScreen({super.key});
  @override Widget build(BuildContext context) {
    final uid=FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(appBar:AppBar(title:Text(serviceText(context, 'मेरे ऑर्डर और स्थिति')), actions: const [CustomerChatAction()]),
      body:uid==null?Center(child:Text(serviceText(context, 'पहले लॉगिन करें।'))):ListView(children:[
        const ServiceBrandPoster(brand: 'seva'),
        _section('खाना','orders','orderStatus','FOOD',Icons.restaurant,uid),
        _section('कैटरिंग','cateringBookings','bookingStatus','CAT',Icons.restaurant_menu,uid),
        _section('काम और सेवाएँ','specialServiceBookings','bookingStatus','WORK',Icons.handyman,uid),
        _section('कारीगर पंजीकरण','serviceWorkers','status','WORKER',Icons.engineering,uid),
        _section('विवाह परिचय','marriageProfiles','status','MARRIAGE',Icons.favorite,uid),
        _section('गाड़ी और कमरा','haridwarTravelBookings','bookingStatus','',Icons.directions_car,uid),
      ]));
  }
  Widget _section(String title,String collection,String field,String prefix,IconData icon,String uid) {
    return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:FirebaseFirestore.instance.collection(collection).where('uid',isEqualTo:uid).snapshots(),
      builder:(context,s){
        if(s.hasError)return ListTile(title:Text(serviceText(context, title)),subtitle:Text(serviceText(context, 'रिकॉर्ड लोड नहीं हुए।')));
        if(!s.hasData)return const LinearProgressIndicator();
        final docs=s.data!.docs.toList()..sort((a,b){
          final x=a.data()['createdAt'],y=b.data()['createdAt'];
          return (y is Timestamp?y.millisecondsSinceEpoch:0).compareTo(x is Timestamp?x.millisecondsSinceEpoch:0);
        });
        return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Padding(padding:const EdgeInsets.all(12),child:Text(serviceText(context, title),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
          if(docs.isEmpty)Padding(padding:EdgeInsets.all(12),child:Text(serviceText(context, 'अभी कोई रिकॉर्ड नहीं।'))),
          for(final doc in docs) _tile(context,doc,field,prefix,icon,collection),
        ]);
      },
    );
  }
  bool collectionPaymentAvailable(String prefix, String status, Map<String, dynamic> data) =>
      (prefix.isEmpty || prefix == 'CAT' || prefix == 'WORK' || prefix == 'VEH' || prefix == 'ROOM') && status == 'confirmed' && data['paymentAmount'] is num &&
      (data['paymentAmount'] as num) > 0 && data['paymentStatus'] != 'verified' &&
      data['paymentStatus'] != 'paid' && data['paymentStatus'] != 'pending_verification';

  String _paymentLabel(dynamic value) {
    switch (value) {
      case 'verified':
      case 'paid': return 'सत्यापित';
      case 'rejected': return 'अस्वीकृत';
      case 'unpaid': return 'भुगतान बाकी';
      case 'pending_verification':
      case 'pending': return 'सत्यापन बाकी';
      default: return 'जानकारी उपलब्ध नहीं';
    }
  }
  String _dateLabel(BuildContext context, dynamic value) {
    if (value is! Timestamp) return '';
    final date = value.toDate().toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '\nदिनांक: ${two(date.day)}/${two(date.month)}/${date.year}';
  }
  Widget _tile(BuildContext context, QueryDocumentSnapshot<Map<String,dynamic>> doc,String field,String prefix,IconData icon,String collection){
    final d=doc.data();
    final p=prefix.isEmpty?(d['bookingType']=='vehicle'?'VEH':'ROOM'):prefix;
    final raw=d[field]?.toString()??'pending';
    final status=raw=='accepted'||raw=='confirmed'?'कन्फर्म':raw=='approved'?'स्वीकृत':raw=='rejected'?'रिजेक्ट / रद्द':raw=='completed'?'पूरा हो गया':raw=='contacted'?'संपर्क किया गया':raw=='paused'?'रोक दिया गया':'प्रतीक्षा में';
    return Card(child:ListTile(leading:Icon(p=='ROOM'?Icons.home:p=='VEH'?Icons.local_taxi:icon),
      title:Text(serviceText(context, status),style:const TextStyle(fontWeight:FontWeight.bold)),
      subtitle:Text(serviceText(context, 'पर्ची ID: ')+p+'-'+doc.id+'\nभुगतान: '+serviceText(context, _paymentLabel(d['paymentStatus']))+_dateLabel(context, d['createdAt']) + (d['assignedProviderName'] is String ? '\nसेवा प्रदाता: ' + d['assignedProviderName'].toString() + (d['assignedProviderPhone'] is String ? ' • ' + d['assignedProviderPhone'].toString() : '') : '')),
      trailing: Wrap(spacing: 2, children: [
        if (prefix == 'WORK' && raw == 'confirmed' && d['customerConfirmed'] != true)
          TextButton(onPressed: () async {
            try {
              await FirebaseFirestore.instance.collection('specialServiceBookings').doc(doc.id).update({
                'customerConfirmed': true, 'updatedAt': FieldValue.serverTimestamp(),
              });
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'आपकी काम-पूर्ण पुष्टि दर्ज हो गई। एडमिन अंतिम हिसाब जाँचेगा।'))));
            } catch (_) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'पुष्टि दर्ज नहीं हुई। कृपया बाद में प्रयास करें।'))));
            }
          }, child: Text(serviceText(context, 'काम पूरा'))),
        if (collectionPaymentAvailable(prefix, raw, d))
          TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
              ServicePaymentScreen(bookingId: doc.id, amount: (d['paymentAmount'] as num).toDouble(),
                collection: collection, prefix: p))),
            child: Text(serviceText(context, 'भुगतान'))),
        TextButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
            ServiceReceiptScreen(collection: collection, id: doc.id, prefix: p, customerMode: true))),
          icon: const Icon(Icons.receipt_long_rounded, size: 17),
          label: Text(serviceText(context, 'पर्ची')),
        ),
      ])));
  }
}
