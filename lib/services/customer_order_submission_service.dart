import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


class CustomerOrderSubmissionService {
  static Future<String> submit({
    required String customerName,
    required String customerPhone,
    required String deliveryAddress,
    required String utr,
    required List<Map<String, dynamic>> items,
    required double total,
    required String screenshotPath,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      throw StateError('ऑर्डर जमा करने से पहले ग्राहक Gmail सत्यापन पूरा करें।');
    }
    if (items.isEmpty || total <= 0) {
      throw StateError('आपका कार्ट खाली है। पहले भोजन चुनें।');
    }
    final cleanName = customerName.trim();
    final cleanPhone = customerPhone.trim();
    final cleanAddress = deliveryAddress.trim();
    final cleanUtr = utr.trim();
    if (cleanName.isEmpty || cleanName.length > 100) {
      throw StateError('कृपया सही ग्राहक नाम दर्ज करें।');
    }
    if (!RegExp(r'^[6-9][0-9]{9}    final screenshot = File(screenshotPath);
    if (!await screenshot.exists()) {
      throw StateError('भुगतान स्क्रीनशॉट उपलब्ध नहीं है। इसे दोबारा चुनें।');
    }
    final bytes = await screenshot.readAsBytes();
    if (bytes.isEmpty || bytes.length > 650000) {
      throw StateError('स्क्रीनशॉट 650 KB से बड़ा है। कृपया छोटा या क्रॉप किया हुआ स्क्रीनशॉट चुनें।');
    }
    final encoded = base64Encode(bytes);
    final extension = screenshotPath.toLowerCase().split('.').last;
    final contentType = extension == 'png' ? 'image/png' : extension == 'webp' ? 'image/webp' : 'image/jpeg';

    final firestore = FirebaseFirestore.instance;
    final orderRef = firestore.collection('orders').doc();
    final proofRef = orderRef.collection('paymentProof').doc('submission');
    final batch = firestore.batch();
    batch.set(orderRef, {
      'uid': user.uid,
      'customerEmail': user.email ?? '',
      'customerName': cleanName,
      'customerPhone': cleanPhone,
      'deliveryAddress': cleanAddress,
      'items': items,
      'total': total,
      'itemCount': items.fold<int>(0, (sum, item) => sum + (item['quantity'] as int? ?? 0)),
      'utr': cleanUtr,
      'orderStatus': 'new',
      'paymentStatus': 'pending_verification',
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(proofRef, {
      'uid': user.uid,
      'imageBase64': encoded,
      'contentType': contentType,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return orderRef.id;
  }
}).hasMatch(cleanPhone)) {
      throw StateError('कृपया 10 अंकों का सही मोबाइल नंबर दर्ज करें।');
    }
    if (cleanAddress.length < 8 || cleanAddress.length > 500) {
      throw StateError('कृपया पूरा डिलीवरी पता दर्ज करें।');
    }
    if (!RegExp(r'^[0-9]{8,20}    final screenshot = File(screenshotPath);
    if (!await screenshot.exists()) {
      throw StateError('भुगतान स्क्रीनशॉट उपलब्ध नहीं है। इसे दोबारा चुनें।');
    }
    final bytes = await screenshot.readAsBytes();
    if (bytes.isEmpty || bytes.length > 650000) {
      throw StateError('स्क्रीनशॉट 650 KB से बड़ा है। कृपया छोटा या क्रॉप किया हुआ स्क्रीनशॉट चुनें।');
    }
    final encoded = base64Encode(bytes);
    final extension = screenshotPath.toLowerCase().split('.').last;
    final contentType = extension == 'png' ? 'image/png' : extension == 'webp' ? 'image/webp' : 'image/jpeg';

    final firestore = FirebaseFirestore.instance;
    final orderRef = firestore.collection('orders').doc();
    final proofRef = orderRef.collection('paymentProof').doc('submission');
    final batch = firestore.batch();
    batch.set(orderRef, {
      'uid': user.uid,
      'customerEmail': user.email ?? '',
      'customerName': customerName.trim(),
      'customerPhone': customerPhone.trim(),
      'deliveryAddress': deliveryAddress.trim(),
      'items': items,
      'total': total,
      'itemCount': items.fold<int>(0, (sum, item) => sum + (item['quantity'] as int? ?? 0)),
      'utr': utr.trim(),
      'orderStatus': 'new',
      'paymentStatus': 'pending_verification',
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(proofRef, {
      'uid': user.uid,
      'imageBase64': encoded,
      'contentType': contentType,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return orderRef.id;
  }
}).hasMatch(cleanUtr)) {
      throw StateError('कृपया 8 से 20 अंकों का सही UTR दर्ज करें।');
    }
    if (items.length > 40) {
      throw StateError('एक ऑर्डर में अधिकतम 40 अलग-अलग आइटम हो सकते हैं।');
    }
    var calculatedTotal = 0.0;
    var calculatedCount = 0;
    for (final item in items) {
      final name = item['name'];
      final price = item['price'];
      final quantity = item['quantity'];
      final lineTotal = item['lineTotal'];
      if (name is! String || name.trim().isEmpty || name.length > 120 ||
          price is! num || price <= 0 ||
          quantity is! int || quantity < 1 || quantity > 99 ||
          lineTotal is! num || (lineTotal - price * quantity).abs() > 0.01) {
        throw StateError('कार्ट में किसी आइटम का विवरण सही नहीं है। कृपया कार्ट दोबारा जाँचें।');
      }
      calculatedTotal += lineTotal.toDouble();
      calculatedCount += quantity;
    }
    if ((calculatedTotal - total).abs() > 0.01 || calculatedCount > 200) {
      throw StateError('ऑर्डर की कुल राशि या मात्रा में अंतर है। कृपया कार्ट दोबारा जाँचें।');
    }
    final screenshot = File(screenshotPath);
    if (!await screenshot.exists()) {
      throw StateError('भुगतान स्क्रीनशॉट उपलब्ध नहीं है। इसे दोबारा चुनें।');
    }
    final bytes = await screenshot.readAsBytes();
    if (bytes.isEmpty || bytes.length > 650000) {
      throw StateError('स्क्रीनशॉट 650 KB से बड़ा है। कृपया छोटा या क्रॉप किया हुआ स्क्रीनशॉट चुनें।');
    }
    final encoded = base64Encode(bytes);
    final extension = screenshotPath.toLowerCase().split('.').last;
    final contentType = extension == 'png' ? 'image/png' : extension == 'webp' ? 'image/webp' : 'image/jpeg';

    final firestore = FirebaseFirestore.instance;
    final orderRef = firestore.collection('orders').doc();
    final proofRef = orderRef.collection('paymentProof').doc('submission');
    final batch = firestore.batch();
    batch.set(orderRef, {
      'uid': user.uid,
      'customerEmail': user.email ?? '',
      'customerName': customerName.trim(),
      'customerPhone': customerPhone.trim(),
      'deliveryAddress': deliveryAddress.trim(),
      'items': items,
      'total': total,
      'itemCount': items.fold<int>(0, (sum, item) => sum + (item['quantity'] as int? ?? 0)),
      'utr': utr.trim(),
      'orderStatus': 'new',
      'paymentStatus': 'pending_verification',
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(proofRef, {
      'uid': user.uid,
      'imageBase64': encoded,
      'contentType': contentType,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return orderRef.id;
  }
}