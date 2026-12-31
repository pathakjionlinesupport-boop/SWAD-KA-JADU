/// Applies a temporary lock after repeated incorrect owner PIN attempts.
class OwnerAttemptGuard {
  OwnerAttemptGuard({this.maximumAttempts = 5,
    this.lockDuration = const Duration(minutes: 1)});

  final int maximumAttempts;
  final Duration lockDuration;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  bool isLockedAt(DateTime now) =>
      _lockedUntil != null && now.isBefore(_lockedUntil!);

  void recordFailure(DateTime now) {
    if (isLockedAt(now)) return;
    _failedAttempts++;
    if (_failedAttempts >= maximumAttempts) {
      _lockedUntil = now.add(lockDuration);
      _failedAttempts = 0;
    }
  }

  void recordSuccess() {
    _failedAttempts = 0;
    _lockedUntil = null;
  }
}
