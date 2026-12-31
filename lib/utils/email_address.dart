/// Normalizes and validates customer email addresses for login and registration.
class EmailAddress {
  const EmailAddress._();

  static String normalize(String value) => value.trim().toLowerCase();

  static bool isValid(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalize(value));
}
