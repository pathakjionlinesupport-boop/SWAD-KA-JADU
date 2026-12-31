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

  test('Registry uses a fixed category set and audit publisher is read-only', () {
    final screen = File('lib/screens/admin_work_registry_screen.dart').readAsStringSync();
    final publisher = File('scripts/publish_admin_work_registry.mjs').readAsStringSync();
    for (final category in [
      'Navigation & Screens',
      'Services & Service Modules',
      'Orders & Payments',
      'Firestore & Data',
      'Security & Access',
      'AI & Governance',
      'Admin Workflow & Draft Box',
      'Localization & Global Settings',
      'Notifications & Updates',
      'Backend & Cloudflare',
      'Android & Release',
      'Testing & Quality',
      'Documentation & Compliance',
      'Retention & Recovery',
      'General & Integration',
    ]) {
      expect(screen, contains(category));
      expect(publisher, contains(category));
    }
    expect(screen, contains('खाना:'));
    expect(publisher, contains("mode:'READ_ONLY_REPORT_ONLY'"));
    expect(publisher, contains('newRegistryRecords:0'));
    expect(publisher, contains('firestoreWrites:0'));
    expect(publisher, isNot(contains('batch.commit')));
    expect(publisher, isNot(contains('batch.set')));
  });

  test('Customer chat title and tooltips use the bilingual service dictionary', () {
    final screen = File('lib/screens/customer_extra_screens.dart').readAsStringSync();
    final dictionary = File('lib/utils/service_localization.dart').readAsStringSync();
    expect(screen, contains("serviceText(context, 'सेवा संगम स्वाद का जादू कस्टमर चैट')"));
    expect(dictionary, contains("'सेवा संगम स्वाद का जादू कस्टमर चैट': 'Seva Sangam Swad Ka Jadu Customer Chat'"));
  });

}
