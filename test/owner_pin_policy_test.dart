import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/services/owner_pin_policy.dart';

void main() {
  test('accepts exactly six numeric digits', () {
    expect(OwnerPinPolicy.isValid('123456'), isTrue);
    expect(OwnerPinPolicy.isValid('000001'), isTrue);
  });

  test('rejects PINs with the wrong length', () {
    expect(OwnerPinPolicy.isValid('12345'), isFalse);
    expect(OwnerPinPolicy.isValid('1234567'), isFalse);
    expect(OwnerPinPolicy.isValid(''), isFalse);
  });

  test('rejects non-numeric characters', () {
    expect(OwnerPinPolicy.isValid('12a456'), isFalse);
    expect(OwnerPinPolicy.isValid('12 456'), isFalse);
  });

  test('confirmation must match a valid six-digit PIN', () {
    expect(OwnerPinPolicy.matches('123456', '123456'), isTrue);
    expect(OwnerPinPolicy.matches('123456', '123457'), isFalse);
    expect(OwnerPinPolicy.matches('12345', '12345'), isFalse);
  });
}
