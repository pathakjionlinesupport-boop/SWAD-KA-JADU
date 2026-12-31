import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app_settings.dart';
import 'platform_catalogue_service.dart';
import 'platform_record_metadata.dart';

class CustomerOrderSubmissionService {
  static Future<String> submit({
    required String customerName,
    required String customerPhone,
    required String deliveryAddress,
    required double deliveryLatitude,
    required double deliveryLongitude,
    required String utr,
    required List<Map<String, dynamic>> items,
    required double total,
    String? screenshotPath,
    required String orderId,
    String? countryCode,
    String? countryName,
    String? city,
    String? currencyCode,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      throw StateError('ऑर्डर जमा करने से पहले ग्राहक Gmail सत्यापन पूरा करें।');
    }

    final cleanName = customerName.trim();
    final cleanPhone = customerPhone.trim();
    final cleanAddress = deliveryAddress.trim();
    final cleanUtr = utr.trim();
    final selectedCountry = (countryCode ?? AppSettings.instance.country.value).toUpperCase();
    final selectedCurrency = (currencyCode ?? AppSettings.instance.currencyCode.value).toUpperCase();
    final selectedCity = (city ?? AppSettings.instance.city.value).trim();
    final domesticPayment = selectedCountry == 'IN';

    if (cleanName.isEmpty || cleanName.length > 100) {
      throw StateError('कृपया सही ग्राहक नाम दर्ज करें।');
    }
    if (!PlatformRecordMetadata.isValidPhone(cleanPhone, selectedCountry)) {
      throw StateError('कृपया 10 अंकों का सही मोबाइल नंबर दर्ज करें।');
    }
    if (cleanAddress.isEmpty || cleanAddress.length > 500 ||
        !deliveryLatitude.isFinite || !deliveryLongitude.isFinite ||
        deliveryLatitude < -90 || deliveryLatitude > 90 ||
        deliveryLongitude < -180 || deliveryLongitude > 180 ||
        selectedCountry.length != 2 || selectedCurrency.isEmpty || selectedCity.isEmpty) {
      throw StateError('कृपया सही वैश्विक देश, शहर और GPS लोकेशन चुनें।');
    }
    if (domesticPayment && !RegExp(r'^[0-9]{8,20}
    if (items.isEmpty || items.length > 40 || !total.isFinite || total <= 0) {
      throw StateError('कार्ट खाली है या उसमें बहुत अधिक आइटम हैं। कृपया कार्ट जाँचें।');
    }

    var calculatedTotal = 0.0;
    var calculatedCount = 0;
    for (final item in items) {
      final name = item['name'];
      final price = item['price'];
      final quantity = item['quantity'];
      final lineTotal = item['lineTotal'];
      if (name is! String ||
          name.trim().isEmpty ||
          name.length > 120 ||
          price is! num ||
          !price.isFinite ||
          price <= 0 ||
          quantity is! int ||
          quantity < 1 ||
          quantity > 99 ||
          lineTotal is! num ||
          !lineTotal.isFinite ||
          (lineTotal - price * quantity).abs() > 0.01) {
        throw StateError('कार्ट में किसी आइटम का विवरण सही नहीं है। कृपया कार्ट दोबारा जाँचें।');
      }
      calculatedTotal += lineTotal.toDouble();
      calculatedCount += quantity;
    }
    if ((calculatedTotal - total).abs() > 0.01 || calculatedCount > 200) {
      throw StateError('ऑर्डर की कुल राशि या मात्रा में अंतर है। कृपया कार्ट दोबारा जाँचें।');
    }

    List<int>? bytes;
    if (domesticPayment) {
      if (screenshotPath == null || screenshotPath.trim().isEmpty) throw StateError('भारत के UPI भुगतान का स्क्रीनशॉट चुनना जरूरी है।');
      final screenshot = File(screenshotPath);
      if (!await screenshot.exists()) throw StateError('भुगतान स्क्रीनशॉट उपलब्ध नहीं है। इसे दोबारा चुनें।');
      bytes = await screenshot.readAsBytes();
      if (bytes.isEmpty || bytes.length > 650000) throw StateError('स्क्रीनशॉट 650 KB से बड़ा है। कृपया छोटा या क्रॉप किया हुआ स्क्रीनशॉट चुनें।');
    }

    // Detect the actual image format from its bytes instead of trusting
    // the picked file's extension. This prevents mislabeled proof records.
    final isJpeg = bytes != null && bytes.length >= 3 &&
        bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    final isPng = bytes != null && bytes.length >= 8 &&
        bytes[0] == 0x89 && bytes[1] == 0x50 &&
        bytes[2] == 0x4E && bytes[3] == 0x47 &&
        bytes[4] == 0x0D && bytes[5] == 0x0A &&
        bytes[6] == 0x1A && bytes[7] == 0x0A;
    final isWebp = bytes != null && bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
    final contentType = isJpeg
        ? 'image/jpeg'
        : isPng
            ? 'image/png'
            : isWebp
                ? 'image/webp'
                : null;
    if (domesticPayment && contentType == null) {
      throw StateError('कृपया JPG, PNG या WEBP प्रारूप का भुगतान स्क्रीनशॉट चुनें।');
    }

    final encoded = bytes == null ? null : base64Encode(bytes);

    final serviceAvailable = await PlatformCatalogueService.instance.isServiceEnabledAtLocation(
      countryCode: selectedCountry, city: selectedCity, serviceId: 'swad_ka_jadu');
    final firestore = FirebaseFirestore.instance;
    final orderRef = firestore.collection('orders').doc(orderId);
    final proofRef = orderRef.collection('paymentProof').doc('submission');

    // Do not read the newly generated order ID before writing. Firestore rules
    // intentionally allow customers to read only existing orders they own;
    // that preflight read was denied for every new order. The order and proof
    // are still written together atomically below.
    final batch = firestore.batch();

    batch.set(orderRef, {\n      'recordId': orderRef.id,\n      'serviceKey': 'swad_ka_jadu',\n      'countryCode': selectedCountry,\n      'countryName': countryName ?? AppSettings.instance.countryName.value,\n      'city': selectedCity,\n      'currencyCode': selectedCurrency,\n      'availabilityStatus': serviceAvailable ? 'available' : 'unavailable',\n      'paymentMethod': domesticPayment ? 'upi' : 'quote_after_review',
      'uid': user.uid,
      'customerEmail': user.email ?? '',
      'customerName': cleanName,
      'customerPhone': cleanPhone,
      'deliveryAddress': cleanAddress,
      'deliveryLatitude': deliveryLatitude,
      'deliveryLongitude': deliveryLongitude,
      'items': items,
      'total': total,
      'itemCount': calculatedCount,
      'utr': cleanUtr,
      'orderStatus': 'new',
      'paymentStatus': domesticPayment ? 'pending_verification' : 'unpaid',
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (domesticPayment && encoded != null && contentType != null) {
      batch.set(proofRef, {
        'uid': user.uid,
        'imageBase64': encoded,
        'contentType': contentType,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    return orderRef.id;
  }
}
).hasMatch(cleanUtr)) {
      throw StateError('भारत के UPI भुगतान के लिए सही UTR दर्ज करें।');
    }
    if (!domesticPayment && cleanUtr.isNotEmpty) {
      throw StateError('भारत के बाहर अभी UPI भुगतान उपलब्ध नहीं है। अनुरोध बिना भुगतान भेजें।');
    }
    if (items.isEmpty || items.length > 40 || !total.isFinite || total <= 0) {
      throw StateError('कार्ट खाली है या उसमें बहुत अधिक आइटम हैं। कृपया कार्ट जाँचें।');
    }

    var calculatedTotal = 0.0;
    var calculatedCount = 0;
    for (final item in items) {
      final name = item['name'];
      final price = item['price'];
      final quantity = item['quantity'];
      final lineTotal = item['lineTotal'];
      if (name is! String ||
          name.trim().isEmpty ||
          name.length > 120 ||
          price is! num ||
          !price.isFinite ||
          price <= 0 ||
          quantity is! int ||
          quantity < 1 ||
          quantity > 99 ||
          lineTotal is! num ||
          !lineTotal.isFinite ||
          (lineTotal - price * quantity).abs() > 0.01) {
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

    // Detect the actual image format from its bytes instead of trusting
    // the picked file's extension. This prevents mislabeled proof records.
    final isJpeg = bytes.length >= 3 &&
        bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    final isPng = bytes.length >= 8 &&
        bytes[0] == 0x89 && bytes[1] == 0x50 &&
        bytes[2] == 0x4E && bytes[3] == 0x47 &&
        bytes[4] == 0x0D && bytes[5] == 0x0A &&
        bytes[6] == 0x1A && bytes[7] == 0x0A;
    final isWebp = bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
    final contentType = isJpeg
        ? 'image/jpeg'
        : isPng
            ? 'image/png'
            : isWebp
                ? 'image/webp'
                : null;
    if (contentType == null) {
      throw StateError('कृपया JPG, PNG या WEBP प्रारूप का भुगतान स्क्रीनशॉट चुनें।');
    }

    final encoded = base64Encode(bytes);

    final firestore = FirebaseFirestore.instance;
    final orderRef = firestore.collection('orders').doc(orderId);
    final proofRef = orderRef.collection('paymentProof').doc('submission');

    // Do not read the newly generated order ID before writing. Firestore rules
    // intentionally allow customers to read only existing orders they own;
    // that preflight read was denied for every new order. The order and proof
    // are still written together atomically below.
    final batch = firestore.batch();

    batch.set(orderRef, {
      'uid': user.uid,
      'customerEmail': user.email ?? '',
      'customerName': cleanName,
      'customerPhone': cleanPhone,
      'deliveryAddress': cleanAddress,
      'deliveryLatitude': deliveryLatitude,
      'deliveryLongitude': deliveryLongitude,
      'items': items,
      'total': total,
      'itemCount': calculatedCount,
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
}
