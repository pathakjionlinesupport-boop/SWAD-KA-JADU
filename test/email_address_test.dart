import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/utils/email_address.dart';

void main() {
  group('EmailAddress', () {
    test('accepts the existing customer Gmail address', () {
      expect(EmailAddress.isValid('pathakjionlinesupport@gmail.com'), isTrue);
    });

    test('trims leading and trailing whitespace before validation', () {
      const email = '  pathakjionlinesupport@gmail.com  ';
      expect(EmailAddress.normalize(email), 'pathakjionlinesupport@gmail.com');
      expect(EmailAddress.isValid(email), isTrue);
    });

    test('normalizes email to lowercase', () {
      expect(
        EmailAddress.normalize('  PATHAKJIONLINESUPPORT@GMAIL.COM  '),
        'pathakjionlinesupport@gmail.com',
      );
    });

    test('rejects malformed email addresses', () {
      expect(EmailAddress.isValid('pathakjionlinesupportgmail.com'), isFalse);
      expect(EmailAddress.isValid('pathakjionlinesupport@gmail'), isFalse);
      expect(EmailAddress.isValid(''), isFalse);
    });
  });
}
