import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Work Registry is Firestore-backed and done requires evidence', () {
    final source = File('lib/screens/admin_work_registry_screen.dart').readAsStringSync();
    expect(source, contains("collection('adminWorkRegistry')"));
    expect(source, contains("'done' &&"));
    expect(source, contains("'evidence'"));
    expect(source, contains("'running' => 'चल रहा है'"));
    expect(source, contains("'blocked' => 'अटका है'"));
    expect(source, contains('firstBlockedAt'));
    expect(source, isNot(contains('static const _items')));
  });
}
