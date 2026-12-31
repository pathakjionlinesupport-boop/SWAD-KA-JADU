import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled Intelligent manual contains the required operating contract', () async {
    final manual = await rootBundle.loadString(
      'assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL.md',
    );
    expect(manual, contains('95% Intelligent / 5% Admin'));
    expect(manual, contains('Draft Box contract'));
    expect(manual, contains('Intelligent readiness protocol'));
    expect(manual, contains('Where data is stored'));
    expect(manual, contains('I AM READY'));
    expect(manual, contains('BLOCKED'));
  });
}
