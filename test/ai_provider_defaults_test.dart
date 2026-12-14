import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/ai/ai_provider_defaults.dart';

void main() {
  test('Gemini is the requested initial provider and model', () {
    expect(AiProviderDefaults.defaultProviderId, 'gemini');
    expect(
      AiProviderDefaults.requestedDefaultModelId,
      'gemini-3.5-flash-lite',
    );
  });

  test('provider is not reported connected before secure setup', () {
    expect(AiProviderDefaults.providerConnectionConfigured, isFalse);
  });

  test('owner approval is permanently required by app defaults', () {
    expect(AiProviderDefaults.ownerApprovalRequired, isTrue);
  });
}
