import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/services/owner_attempt_guard.dart';

void main() {
  final start = DateTime(2026, 12, 15, 10);

  test('locks after five incorrect attempts', () {
    final guard = OwnerAttemptGuard();
    for (var attempt = 0; attempt < 4; attempt++) {
      guard.recordFailure(start);
      expect(guard.isLockedAt(start), isFalse);
    }
    guard.recordFailure(start);
    expect(guard.isLockedAt(start), isTrue);
  });

  test('lock remains active until one minute has passed', () {
    final guard = OwnerAttemptGuard();
    for (var attempt = 0; attempt < 5; attempt++) {
      guard.recordFailure(start);
    }
    expect(guard.isLockedAt(start.add(const Duration(seconds: 59))), isTrue);
    expect(guard.isLockedAt(start.add(const Duration(minutes: 1))), isFalse);
  });

  test('successful verification clears the failure count and lock', () {
    final guard = OwnerAttemptGuard();
    for (var attempt = 0; attempt < 5; attempt++) {
      guard.recordFailure(start);
    }
    guard.recordSuccess();
    expect(guard.isLockedAt(start), isFalse);
    for (var attempt = 0; attempt < 4; attempt++) {
      guard.recordFailure(start);
    }
    expect(guard.isLockedAt(start), isFalse);
  });
}
