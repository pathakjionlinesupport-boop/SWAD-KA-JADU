import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String customerScreen;
  late String worker;
  late String rulesScreen;

  setUpAll(() {
    customerScreen = File('lib/screens/customer_extra_screens.dart').readAsStringSync();
    worker = File('cloudflare/admin-control-room/src/index.js').readAsStringSync();
    rulesScreen = File('lib/screens/admin_ai_rules_screen.dart').readAsStringSync();
  });

  test('customer chat and support tooltips use provider-neutral visible labels', () {
    expect(customerScreen, contains("title: Text(serviceText(context, 'सेवा संगम स्वाद का जादू कस्टमर चैट'))"));
    expect(customerScreen, contains("isError ? (hi ? 'सहायता संदेश' : 'Support message')"));
    expect(customerScreen, contains("hi ? 'सेवा संगम स्वाद का जादू कस्टमर चैट' : 'Seva Sangam Swad Ka Jadu Customer Chat'"));
    expect(customerScreen, isNot(contains('I am ready')));
    expect(customerScreen, isNot(contains('मैं तैयार हूँ')));
    final supportStart = customerScreen.indexOf('class _CustomerSupportScreenState');
    final supportEnd = customerScreen.indexOf('\\nclass ', supportStart + 1);
    final supportScreen = customerScreen.substring(supportStart, supportEnd < 0 ? customerScreen.length : supportEnd);
    expect(RegExp(r'appBar:\\s*AppBar').allMatches(supportScreen).length, 1);
    expect(customerScreen, isNot(contains("title: Text(hi ? 'ग्राहक सहायता' : 'Customer Support')")));
    expect(customerScreen, contains("tooltip: serviceText(context, 'सेवा संगम स्वाद का जादू कस्टमर चैट')"));
    expect(customerScreen, contains("tooltip: hi ? 'ग्राहक सहायता' : 'Customer support'"));
  });

  test('customer endpoint reads private customer rules and records readiness before model call', () {
    final start = worker.indexOf('async function customerGeminiChat');
    final end = worker.indexOf('async function githubRequest', start);
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final route = worker.substring(start, end);
    expect(route, contains("SELECT rules_text, version FROM ai_governance_rules WHERE scope = 'customer'"));
    expect(route, contains('recordAiReadiness(env, "customer", Number(rules.version), claims.uid, "CUSTOMER_RULES_READ")'));
    expect(route, isNot(contains('readyMessage: "I am ready"')));
    expect(route, isNot(contains('I am ready')));
    expect(route, contains('const english = body.language === "en"'));
    expect(route, contains('Answer only these topics'));
    expect(route, contains('आप केवल इन विषयों में उत्तर दें'));
    expect(route, contains('answer = answer.replace(/\\*/g, "").trim()'));
    expect(route, contains('FIXED NON-EDITABLE RULES'));
    expect(route, contains('privateRequest'));
    expect(route, isNot(contains('body.rulesText')));
    expect(route.indexOf('recordAiReadiness'), lessThan(route.indexOf('await fetch(')));
  });

  test('Admin rulebook has separate editable rule sections and immutable fixed policies', () {
    expect(rulesScreen, contains('एडमिन Intelligence के नियम'));
    expect(rulesScreen, contains('कस्टमर चैट के नियम'));
    expect(rulesScreen, contains('यह नियम फिक्स है'));
    expect(rulesScreen, contains('नया नियम जोड़ें'));
    expect(rulesScreen, contains('आखिरी कस्टम नियम हटाएँ'));
    expect(rulesScreen, contains('_fixedRules'));
    final service = File('lib/services/gemini_api_service.dart').readAsStringSync();
    expect(service, contains('return answer.trim();'));
    expect(service, isNot(contains("return 'I am ready")));
  });
}
