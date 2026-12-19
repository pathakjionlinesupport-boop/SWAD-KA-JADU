import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../screens/customer_flow.dart' show CartLine;

class CustomerOrderSubmissionService {
  static Future<String> submit({
    required String customerName,
    required String customerPhone,
    required String deliveryAddress,
    required String utr,
    required List<CartLine> lines,
    required double total,
    required String screenshotPath,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      throw StateError('ऑर्डर जमा करने से पहले ग्राहक Gmail सत्यापन पूरा करें।');
    }
    if (lines.isEmpty || total <= 0) {
      throw StateError('आपका कार्ट खाली है। पहले भोजन चुनें।');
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
      'items': lines.map((line) => {
        'name': line.item.name,
        'price': line.item.price,
        'quantity': line.quantity,
        'lineTotal': line.total,
      }).toList(),
      'total': total,
      'itemCount': lines.fold<int>(0, (sum, line) => sum + line.quantity),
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