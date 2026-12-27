import 'dart:ui' show ImageByteFormat;
import '../utils/service_localization.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../widgets/brand_identity.dart';
import '../widgets/service_brand_poster.dart';

class ServiceReceiptScreen extends StatefulWidget {
  const ServiceReceiptScreen({super.key, required this.collection, required this.id, required this.prefix, this.printMode=false, this.customerMode=false});
  final String collection, id, prefix;
  final bool printMode, customerMode;
  @override State<ServiceReceiptScreen> createState()=>_ServiceReceiptScreenState();
}
class _ServiceReceiptScreenState extends State<ServiceReceiptScreen> {
  final _receipt = GlobalKey();
  bool _busy=false;
  late Future<DocumentSnapshot<Map<String, dynamic>>>? _proof =
      widget.collection == 'orders' && !widget.printMode
          ? FirebaseFirestore.instance.collection(widget.collection).doc(widget.id)
              .collection('paymentProof').doc('submission').get()
          : null;

  Widget _paymentProof() {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _proof,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ListTile(title: Text(serviceText(context, 'भुगतान स्क्रीनशॉट लोड नहीं हुआ')),
            trailing: TextButton(onPressed: () => setState(() {
              _proof = FirebaseFirestore.instance.collection(widget.collection).doc(widget.id)
                .collection('paymentProof').doc('submission').get();
            }), child: Text(serviceText(context, 'फिर प्रयास करें'))));
        }
        if (!snapshot.hasData) {
          return ListTile(title: Text(serviceText(context, 'भुगतान स्क्रीनशॉट लोड हो रहा है…')));
        }
        final encoded = snapshot.data!.data()?['imageBase64'];
        if (encoded is! String || encoded.isEmpty) {
          return ListTile(title: Text(serviceText(context, 'भुगतान स्क्रीनशॉट उपलब्ध नहीं है')));
        }
        try {
          final bytes = base64Decode(encoded);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(serviceText(context, 'ग्राहक का भुगतान स्क्रीनशॉट'), style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Image.memory(bytes, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Text(serviceText(context, 'स्क्रीनशॉट पढ़ा नहीं जा सका।'))),
            Text(serviceText(context, 'भुगतान की पुष्टि बैंक रिकॉर्ड से करें।')),
          ]);
        } catch (_) {
          return ListTile(title: Text(serviceText(context, 'स्क्रीनशॉट पढ़ा नहीं जा सका')));
        }
      },
    );
  }
  String _statusLabel(dynamic value) {
    switch (value) {
      case 'new': return 'नया';
      case 'accepted':
      case 'confirmed': return 'स्वीकृत';
      case 'rejected': return 'रिजेक्ट';
      case 'pending': return 'प्रतीक्षारत';
      case 'pending_verification': return 'सत्यापन बाकी';
      case 'unpaid': return 'भुगतान बाकी';
      case 'approved': return 'स्वीकृत';
      case 'contacted': return 'संपर्क किया गया';
      case 'paused': return 'रोक दिया गया';
      case 'paid':
      case 'verified': return 'भुगतान सत्यापित';
      default: return value?.toString() ?? '';
    }
  }
  String get displayId=>widget.prefix+'-'+widget.id;
  Future<void> _setPaymentStatus(String value) async {
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(serviceText(context, value == 'verified' ? 'भुगतान सत्यापित करें?' : 'भुगतान अस्वीकार करें?')),
      content: Text(displayId),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(serviceText(context, 'वापस'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(serviceText(context, 'हाँ'))),
      ],
    ));
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection(widget.collection).doc(widget.id).update({
        'paymentStatus': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(serviceText(context, value == 'verified' ? 'भुगतान सत्यापित दर्ज हो गया।' : 'भुगतान अस्वीकार दर्ज हो गया।')),
        ));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(serviceText(context, 'भुगतान स्थिति अपडेट नहीं हुई।'))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _status(String value) async {
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:Text(serviceText(context, value=='accepted'?'ऑर्डर कन्फर्म करें?':'ऑर्डर कैंसिल करें?')),
      content:Text(displayId),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(serviceText(context, 'वापस'))),
      TextButton(onPressed:()=>Navigator.pop(c,true),child:Text(serviceText(context, 'हाँ')))],
    ));
    if(ok!=true||!mounted)return;
    setState(()=>_busy=true);
    try {
      final field=widget.collection=='orders'?'orderStatus':'bookingStatus';
      final status=widget.collection=='orders'?value:(value=='accepted'?'confirmed':'rejected');
      await FirebaseFirestore.instance.collection(widget.collection).doc(widget.id).update({field:status,'updatedAt':FieldValue.serverTimestamp()});
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(serviceText(context, value=='accepted'?'ऑर्डर कन्फर्म हो गया।':'ऑर्डर कैंसिल हो गया।'))));
    } catch(e) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(serviceText(context, 'स्थिति सेव नहीं हुई।'))));
    } finally {if(mounted)setState(()=>_busy=false);}
  }
  // Mark a verified food order complete only after delivery is confirmed.
  Future<void> _complete() async {
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(serviceText(context, 'डिलीवरी पूरी हुई?')),
      content: Text(serviceText(context, 'पुष्टि के बाद यह ऑर्डर मासिक पात्रता में गिना जाएगा।')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(serviceText(context, 'वापस'))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(serviceText(context, 'पुष्टि करें'))),
      ],
    ));
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final ref = FirebaseFirestore.instance.collection('orders').doc(widget.id);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final doc = await tx.get(ref);
        final data = doc.data();
        if (data == null || data['paymentStatus'] != 'verified' ||
            data['orderStatus'] != 'accepted') {
          throw StateError('Order must be accepted and payment verified');
        }
        tx.update(ref, {'orderStatus': 'completed',
          'completedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp()});
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(serviceText(context, 'ऑर्डर पूरा दर्ज हुआ।'))));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(serviceText(context, 'स्थिति सेव नहीं हुई। भुगतान और ऑर्डर की स्थिति जाँचें।'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  Future<void> _print() async {
    setState(()=>_busy=true);
    try {
      final boundary=_receipt.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image=await boundary.toImage(pixelRatio:2);
      final bytes=await image.toByteData(format:ImageByteFormat.png);
      if(bytes==null)throw StateError('Receipt image unavailable');
      final data=bytes.buffer.asUint8List();
      final doc=pw.Document();
      final width=58*PdfPageFormat.mm;
      final height=width*image.height/image.width;
      doc.addPage(pw.Page(pageFormat:PdfPageFormat(width,height,marginAll:0),build:(_)=>pw.Image(pw.MemoryImage(data),fit:pw.BoxFit.contain)));
      image.dispose();
      await Printing.layoutPdf(onLayout:(_)=>doc.save(),name:displayId,format:PdfPageFormat(width,height,marginAll:0),dynamicLayout:false);
    } catch(e) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(serviceText(context, 'प्रिंट नहीं खुला। प्रिंटर सेटिंग जाँचें।'))));
    } finally {if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(serviceText(context, widget.printMode?'प्रिंट पर्ची':widget.customerMode?'मेरी बुकिंग की पर्ची':'ऑर्डर पर्ची'))),
    body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
      stream:FirebaseFirestore.instance.collection(widget.collection).doc(widget.id).snapshots(),
      builder:(c,s){
        if(s.hasError)return Center(child:Text(serviceText(context, 'पर्ची लोड नहीं हुई।')));
        if(!s.hasData)return Center(child:CircularProgressIndicator());
        final d=s.data!.data();
        if(d==null)return Center(child:Text(serviceText(context, 'रिकॉर्ड नहीं मिला।')));
        if(widget.customerMode && d['uid'] != FirebaseAuth.instance.currentUser?.uid) {
          return Center(child:Text(serviceText(context, 'यह पर्ची आपके खाते से संबंधित नहीं है।')));
        }
        final items=d['items'];
        final title=widget.prefix=='FOOD'?'खाना':widget.prefix=='CAT'?'कैटरिंग':widget.prefix=='VEH'?'गाड़ी':widget.prefix=='WORK'?'काम / सेवा':widget.prefix=='ROOM'?'कमरा':widget.prefix=='MARRIAGE'?'विवाह परिचय':widget.prefix=='WORKER'?'कारीगर पंजीकरण':'सेवा';
        final icon=widget.prefix=='FOOD'?Icons.restaurant:widget.prefix=='CAT'?Icons.restaurant_menu:widget.prefix=='VEH'?Icons.local_taxi:widget.prefix=='WORK'?Icons.handyman:widget.prefix=='MARRIAGE'?Icons.favorite:widget.prefix=='WORKER'?Icons.engineering:Icons.home;
        final status=d[widget.collection=='orders'?'orderStatus':(widget.collection=='marriageProfiles'||widget.collection=='serviceWorkers'?'status':'bookingStatus')]??'pending';
        final rows=<Widget>[];
        String displayValue(dynamic value) {
          if (value is Timestamp) {
            final date = value.toDate().toLocal();
            return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
          }
          return value?.toString() ?? '';
        }
        void line(String label,dynamic value){final shown=displayValue(value);if(shown.isNotEmpty)rows.add(Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Text(serviceText(context, label)+': '+shown)));}
        line('पर्ची ID',displayId);line('सेवा',title);line('ग्राहक',d['customerName']??d['name']);line('मोबाइल',d['customerPhone']??d['phone']);
        line('पता',d['deliveryAddress']??d['eventAddress']);
        line('सेवा श्रेणी',d['serviceCategory']??d['category']);line('काम / हुनर',d['workType']??d['skills']);
        line('विवरण',d['description']??d['about']);line('काम की जगह',d['serviceAddress']??d['serviceArea']);
        line('काम की तारीख',d['preferredDate']);line('अनुभव वर्ष',d['experienceYears']);line('अपेक्षित दर',d['expectedRate']);
        line('प्रोफाइल प्रकार',d['profileType']);line('आयु',d['age']);line('शिक्षा',d['education']);line('पेशा',d['profession']);line('शहर',d['city']);
        line('पिकअप',d['pickupLocation']);line('ड्रॉप',d['dropLocation']);
        line('गाड़ी',d['vehicleType']);line('कमरा',d['roomType']);line('कमरों की संख्या',d['roomCount']);
        line('चेक-इन',d['checkInDate']??d['startDate']);line('चेक-आउट',d['checkOutDate']??d['endDate']);
        line('यात्रा',d['travelDate']);line('यात्री',d['peopleCount']);line('कार्यक्रम',d['eventType']);line('कार्यक्रम तारीख',d['eventDate']);line('मेहमान',d['guestCount']);
        if(items is List){for(final item in items){if(item is Map){line('आइटम', (item['name']??'आइटम').toString()+' × '+(item['quantity']??1).toString()+(item['lineTotal']!=null?'  ₹'+item['lineTotal'].toString():''));}}}
        line('कुल राशि',d['total']??d['paymentAmount']??d['quotedAmount']);line('UTR',d['paymentUtr']??d['utr']);line('भुगतान',_statusLabel(d['paymentStatus']));line('स्थिति',_statusLabel(status));line('अन्य जानकारी',d['notes']);
        return ListView(padding:const EdgeInsets.all(12),children:[
          ServiceBrandPoster(brand: widget.collection == 'orders' ? 'food' : widget.collection == 'cateringBookings' ? 'daawat' : widget.collection == 'haridwarTravelBookings' ? 'yatra' : 'ghar'),
          Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:300),child:RepaintBoundary(key:_receipt,child:Container(
            color:Colors.white,padding:const EdgeInsets.all(12),child:DefaultTextStyle(style:const TextStyle(color:Colors.black,fontSize:13),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Center(child:BrandEmblem(size:48)),
              Text(serviceText(context, 'SEVA SANGAM'),textAlign:TextAlign.center,style:TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:Colors.black)),
              Text(serviceText(context, 'SERVICES • BOOKINGS • TRUST'),textAlign:TextAlign.center,style:TextStyle(fontSize:9,fontWeight:FontWeight.bold,color:Colors.black)),
              Text(serviceText(context, 'हर सेवा, एक ही जगह'),textAlign:TextAlign.center,style:TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:Colors.black)),
              const Divider(color:Colors.black),
              Icon(icon,color:Colors.black,size:30),
              Text(serviceText(context, title)+' • '+serviceText(context, 'ऑर्डर पर्ची'),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold,color:Colors.black)),
              const Divider(color:Colors.black),
              ...rows,
              const Divider(color:Colors.black),
              Text(serviceText(context, 'SEVA SANGAM • मुहर'),textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.bold,color:Colors.black)),
              Text(serviceText(context, 'हमारी सेवा चुनने के लिए धन्यवाद। फिर पधारें!'),textAlign:TextAlign.center,style:TextStyle(color:Colors.black)),
            ])),
          )))),
          const SizedBox(height:12),
          if (_proof != null) _paymentProof(),
          if(widget.printMode || widget.customerMode)
            ElevatedButton.icon(onPressed:_busy?null:_print,icon:const Icon(Icons.print),label:Text(serviceText(context, 'पर्ची प्रिंट करें')))
          else
            Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
              ElevatedButton.icon(onPressed:_busy?null:()=>_status('accepted'),icon:const Icon(Icons.check),label:Text(serviceText(context, 'एक्सेप्ट'))),
              OutlinedButton.icon(onPressed:_busy?null:()=>_status('rejected'),icon:const Icon(Icons.close),label:Text(serviceText(context, 'रिजेक्ट'))),
              if(!widget.customerMode && widget.collection!='orders' && d['paymentStatus']=='pending_verification' && (d['paymentUtr'] is String) && (d['paymentUtr'] as String).isNotEmpty)
                ElevatedButton.icon(onPressed:_busy?null:()=>_setPaymentStatus('verified'),icon:const Icon(Icons.verified_rounded),label:Text(serviceText(context, 'भुगतान सत्यापित'))),
              if(!widget.customerMode && widget.collection!='orders' && d['paymentStatus']=='pending_verification' && (d['paymentUtr'] is String) && (d['paymentUtr'] as String).isNotEmpty)
                OutlinedButton.icon(onPressed:_busy?null:()=>_setPaymentStatus('rejected'),icon:const Icon(Icons.report_gmailerrorred_rounded),label:Text(serviceText(context, 'भुगतान अस्वीकार'))),
              if(widget.collection=='orders' && status=='accepted' && d['paymentStatus']=='verified')
                ElevatedButton.icon(onPressed:_busy?null:_complete,icon:const Icon(Icons.done_all),label:Text(serviceText(context, 'डिलीवरी पूर्ण'))),
              if(status=='accepted'||status=='confirmed'||status=='rejected'||status=='completed')
                ElevatedButton.icon(onPressed:_busy?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ServiceReceiptScreen(collection:widget.collection,id:widget.id,prefix:widget.prefix,printMode:true))),icon:const Icon(Icons.print),label:Text(serviceText(context, 'प्रिंट पर्ची'))),
            ]),
        ]);
      },
    ),
  );
}
