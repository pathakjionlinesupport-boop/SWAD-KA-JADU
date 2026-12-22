import 'package:cloud_firestore/cloud_firestore.dart';

/// Stores customer-owned profile data and allocates a permanent sequential ID.
/// The Firestore security rules must be published before this service is usable.
class CustomerProfileStore {
  CustomerProfileStore._();

  static final instance = CustomerProfileStore._();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Customer IDs keep the existing centrally allocated sequence, but use a
  // customer-specific prefix so they can never be confused with other records.
  // The underlying customerNumber remains unchanged for backward compatibility.
  String _formatCustomerId(int number) =>
      'SKJ-CUS-${number.toString().padLeft(6, '0')}';

  Future<String> createOrGetProfile({
    required String uid,
    required String email,
    required String name,
    required String phone,
    required String dateOfBirth,
    required String gender,
  }) async {
    final customerRef = _firestore.collection('customers').doc(uid);
    final counterRef = _firestore.collection('system').doc('customerCounter');

    return _firestore.runTransaction<String>((transaction) async {
      final existing = await transaction.get(customerRef);
      if (existing.exists) {
        final number = existing.data()?['customerNumber'];
        if (number is! int || number < 1) {
          throw StateError('ग्राहक रिकॉर्ड में आईडी संख्या अमान्य है।');
        }
        return _formatCustomerId(number);
      }

      final counter = await transaction.get(counterRef);
      final currentNumber = counter.exists
          ? (counter.data()?['value'] as int? ?? 0)
          : 0;
      if (currentNumber < 0) {
        throw StateError('ग्राहक आईडी काउंटर अमान्य है।');
      }
      final nextNumber = currentNumber + 1;

      transaction.set(counterRef, {'value': nextNumber});
      transaction.set(customerRef, {
        'uid': uid,
        'email': email,
        'name': name,
        'phone': phone,
        'dateOfBirth': dateOfBirth,
        'gender': gender,
        'customerNumber': nextNumber,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return _formatCustomerId(nextNumber);
    });
  }
  /// Saves optional customer cashback destination details to the authenticated
  /// customer's private Firestore profile so approved admins can review them.
  Future<void> saveCashbackPaymentDetails({
    required String uid,
    required String upiId,
    required String qrBase64,
  }) async {
    final cleanUpi = upiId.trim();
    if (cleanUpi.isNotEmpty &&
        !RegExp(r"^[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+$").hasMatch(cleanUpi)) {
      throw StateError('कैशबैक UPI ID सही नहीं है।');
    }
    if (qrBase64.length > 400000) {
      throw StateError('कैशबैक QR फोटो बहुत बड़ी है।');
    }
    await _firestore.collection('customers').doc(uid).update({
      'cashbackUpiId': cleanUpi,
      'cashbackQrBase64': qrBase64,
      'cashbackDetailsUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

}
