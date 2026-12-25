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

  test('paid tools and subscriptions are permanently disabled', () {
    expect(AiProviderDefaults.paidToolsAllowed, isFalse);
    expect(AiProviderDefaults.paidSubscriptionsAllowed, isFalse);
    expect(AiProviderDefaults.preferOpenSource, isFalse);
    expect(AiProviderDefaults.preferOfflineAi, isFalse);
    expect(AiProviderDefaults.existingGeminiAllowedOnlyAtZeroCost, isTrue);
  });

  test('owner approval is permanently required by app defaults', () {
    expect(AiProviderDefaults.ownerApprovalRequired, isTrue);
  });
}
