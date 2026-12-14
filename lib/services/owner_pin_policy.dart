/// Shared validation rules for the owner's six-digit PIN.
class OwnerPinPolicy {
  const OwnerPinPolicy._();

  static final RegExp _sixDigits = RegExp(r'^\d{6}$');

  static bool isValid(String pin) => _sixDigits.hasMatch(pin);

  static bool matches(String first, String confirmation) =>
      isValid(first) && first == confirmation;
}
