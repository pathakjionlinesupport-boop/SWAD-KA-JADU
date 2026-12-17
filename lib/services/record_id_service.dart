import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Record types with independent, centrally allocated ID sequences.
/// Customer IDs are managed by CustomerProfileStore for backward compatibility.
/// Order IDs will be allocated atomically with order creation in the order flow.
enum RecordIdType {
  product('PRD', 'product'),
  bill('BIL', 'bill'),
  payment('PAY', 'payment'),
  complaint('CMP', 'complaint'),
  refund('REF', 'refund'),
  supplier('SUP', 'supplier'),
  stock('STK', 'stock'),
  expense('EXP', 'expense');

  const RecordIdType(this.prefix, this.counterKey);

  final String prefix;
  final String counterKey;
}

/// Allocates unique IDs using Firestore transactions.
///
/// Firestore security rules restrict these counters to verified, approved
/// administrators. A transaction makes concurrent allocations atomic.
class RecordIdService {
  RecordIdService._();

  static final instance = RecordIdService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> nextId(RecordIdType type) async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('रिकॉर्ड आईडी बनाने के लिए सत्यापित एडमिन लॉगिन जरूरी है।');
    }

    final counterRef = _firestore
        .collection('system')
        .doc('idCounters')
        .collection('sequences')
        .doc(type.counterKey);

    final number = await _firestore.runTransaction<int>((transaction) async {
      final snapshot = await transaction.get(counterRef);
      final rawValue = snapshot.data()?['value'];
      if (snapshot.exists && rawValue is! int) {
        throw StateError('रिकॉर्ड आईडी काउंटर का डेटा अमान्य है।');
      }
      final current = rawValue as int? ?? 0;
      if (current < 0) {
        throw StateError('रिकॉर्ड आईडी काउंटर अमान्य है।');
      }
      final next = current + 1;
      transaction.set(counterRef, {'value': next});
      return next;
    });

    return 'SKJ-${type.prefix}-${number.toString().padLeft(6, '0')}';
  }
}
