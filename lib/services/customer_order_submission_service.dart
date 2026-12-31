import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'app_settings.dart';
import 'currency_conversion_service.dart';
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
    final requestedCurrency = (currencyCode ?? AppSettings.instance.currencyCode.value).toUpperCase();
    final selectedCity = (city ?? AppSettings.instance.city.value).trim();
    final domesticPayment = selectedCountry == 'IN';

    if (cleanName.isEmpty || cleanName.length > 100) throw StateError('कृपया सही ग्राहक नाम दर्ज करें।');
    if (!PlatformRecordMetadata.isValidPhone(cleanPhone, selectedCountry)) {
      throw StateError('कृपया देश के अनुसार सही मोबाइल नंबर दर्ज करें।');
    }
    if (cleanAddress.isEmpty || cleanAddress.length > 500 ||
        !deliveryLatitude.isFinite || !deliveryLongitude.isFinite ||
        deliveryLatitude < -90 || deliveryLatitude > 90 ||
        deliveryLongitude < -180 || deliveryLongitude > 180 ||
        !RegExp(r'^[A-Z]{2}$').hasMatch(selectedCountry) ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(requestedCurrency) ||
        selectedCity.isEmpty || selectedCity.length > 100) {
      throw StateError('कृपया सही देश, मुद्रा, शहर और GPS लोकेशन चुनें।');
    }

    if (domesticPayment) {
      if (!RegExp(r'^[0-9]{8,20}$').hasMatch(cleanUtr)) {
        throw StateError('भारत के UPI भुगतान के लिए सही UTR दर्ज करें।');
      }
      if (screenshotPath == null || screenshotPath.trim().isEmpty) {
        throw StateError('भारत के UPI भुगतान का स्क्रीनशॉट चुनना जरूरी है।');
      }
    } else if (cleanUtr.isNotEmpty || screenshotPath != null) {
      throw StateError('भारत के बाहर अभी UPI भुगतान उपलब्ध नहीं है। अनुरोध बिना भुगतान भेजें।');
    }

    if (items.isEmpty || items.length > 40 || !total.isFinite || total <= 0) {
      throw StateError('कार्ट खाली है या उसमें बहुत अधिक आइटम हैं। कृपया कार्ट जाँचें।');
    }

    var calculatedTotalInr = 0.0;
    var calculatedCount = 0;
    for (final item in items) {
      final name = item['name'];
      final price = item['price'];
      final quantity = item['quantity'];
      final lineTotal = item['lineTotal'];
      if (name is! String || name.trim().isEmpty || name.length > 120 ||
          price is! num || !price.isFinite || price <= 0 ||
          quantity is! int || quantity < 1 || quantity > 99 ||
          lineTotal is! num || !lineTotal.isFinite ||
          (lineTotal - price * quantity).abs() > 0.01) {
        throw StateError('कार्ट में किसी आइटम का विवरण सही नहीं है। कृपया कार्ट दोबारा जाँचें।');
      }
      calculatedTotalInr += lineTotal.toDouble();
      calculatedCount += quantity;
    }
    if ((calculatedTotalInr - total).abs() > 0.01 || calculatedCount > 200) {
      throw StateError('ऑर्डर की कुल राशि या मात्रा में अंतर है। कृपया कार्ट दोबारा जाँचें।');
    }

    // Prices are maintained in INR as the source currency. Convert each line
    // for the customer's country when a verified FX rate is available. If the
    // rate service is unavailable, still accept the foreign request in INR
    // and mark the requested local currency for Admin quotation.
    var converted = requestedCurrency == 'INR';
    final localItems = <Map<String, dynamic>>[];
    for (final item in items) {
      final priceInr = (item['price'] as num).toDouble();
      final lineInr = (item['lineTotal'] as num).toDouble();
      final priceLocal = requestedCurrency == 'INR'
        ? priceInr
        : await CurrencyConversionService.instance.convertInr(priceInr, requestedCurrency);
      final lineLocal = requestedCurrency == 'INR'
        ? lineInr
        : await CurrencyConversionService.instance.convertInr(lineInr, requestedCurrency);
      if (priceLocal == null || lineLocal == null) converted = false;
      localItems.add({
        ...item,
        'priceInr': priceInr,
        'lineTotalInr': lineInr,
        'price': priceLocal ?? priceInr,
        'lineTotal': lineLocal ?? lineInr,
      });
    }
    if (!converted && requestedCurrency != 'INR') {
      for (var i = 0; i < localItems.length; i++) {
        localItems[i]['price'] = localItems[i]['priceInr'];
        localItems[i]['lineTotal'] = localItems[i]['lineTotalInr'];
      }
    }
    final storedCurrency = converted ? requestedCurrency : 'INR';
    final localTotal = converted
      ? (requestedCurrency == 'INR'
        ? calculatedTotalInr
        : (await CurrencyConversionService.instance.convertInr(calculatedTotalInr, requestedCurrency) ?? calculatedTotalInr))
      : calculatedTotalInr;
    if (converted && requestedCurrency != 'INR' &&
        (await CurrencyConversionService.instance.convertInr(calculatedTotalInr, requestedCurrency)) == null) {
      throw StateError('मुद्रा दर दोबारा सत्यापित नहीं हुई। कृपया फिर प्रयास करें।');
    }

    List<int>? bytes;
    if (domesticPayment) {
      final screenshot = File(screenshotPath!);
      if (!await screenshot.exists()) throw StateError('भुगतान स्क्रीनशॉट उपलब्ध नहीं है। इसे दोबारा चुनें।');
      bytes = await screenshot.readAsBytes();
      if (bytes.isEmpty || bytes.length > 650000) throw StateError('स्क्रीनशॉट 650 KB से बड़ा है। कृपया छोटा या क्रॉप किया हुआ स्क्रीनशॉट चुनें।');
    }

    final isJpeg = bytes != null && bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    final isPng = bytes != null && bytes.length >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50 &&
      bytes[2] == 0x4E && bytes[3] == 0x47 && bytes[4] == 0x0D && bytes[5] == 0x0A &&
      bytes[6] == 0x1A && bytes[7] == 0x0A;
    final isWebp = bytes != null && bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
    final contentType = isJpeg ? 'image/jpeg' : isPng ? 'image/png' : isWebp ? 'image/webp' : null;
    if (domesticPayment && contentType == null) throw StateError('कृपया JPG, PNG या WEBP प्रारूप का भुगतान स्क्रीनशॉट चुनें।');
    final encoded = bytes == null ? null : base64Encode(bytes);

    final serviceAvailable = await PlatformCatalogueService.instance.isServiceEnabledAtLocation(
      countryCode: selectedCountry, city: selectedCity, serviceId: 'swad_ka_jadu',
    );
    final firestore = FirebaseFirestore.instance;
    final orderRef = firestore.collection('orders').doc(orderId);
    final proofRef = orderRef.collection('paymentProof').doc('submission');
    final batch = firestore.batch();

    batch.set(orderRef, {
      'recordId': orderRef.id,
      'serviceKey': 'swad_ka_jadu',
      'countryCode': selectedCountry,
      'countryName': countryName ?? AppSettings.instance.countryName.value,
      'city': selectedCity,
      'currencyCode': storedCurrency,
      'requestedCurrencyCode': requestedCurrency,
      'currencyConversionStatus': converted ? 'converted' : 'rate_unavailable',
      'baseCurrencyCode': 'INR',
      'baseTotalInr': calculatedTotalInr,
      'availabilityStatus': serviceAvailable ? 'available' : 'unavailable',
      'paymentMethod': domesticPayment ? 'upi' : 'quote_after_review',
      'uid': user.uid,
      'customerEmail': user.email ?? '',
      'customerName': cleanName,
      'customerPhone': cleanPhone,
      'deliveryAddress': cleanAddress,
      'deliveryLatitude': deliveryLatitude,
      'deliveryLongitude': deliveryLongitude,
      'items': localItems,
      'productIds': localItems.map((item) => item['productId']).whereType<String>().toSet().toList(),
      'total': localTotal,
      'itemCount': calculatedCount,
      'utr': cleanUtr,
      'orderStatus': 'new',
      'paymentStatus': domesticPayment ? 'pending_verification' : 'unpaid',
      'createdAt': FieldValue.serverTimestamp(),
    });
    for (final productId in localItems.map((item) => item['productId']).whereType<String>().toSet()) {
      batch.set(firestore.collection('productOrderLinks').doc(productId), {
        'productId': productId,
        'orderCount': FieldValue.increment(1),
        'lastOrderId': orderRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    if (domesticPayment && encoded != null && contentType != null) {
      batch.set(proofRef, {
        'uid': user.uid, 'imageBase64': encoded, 'contentType': contentType,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    return orderRef.id;
  }
}
