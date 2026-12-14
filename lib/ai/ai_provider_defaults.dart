/// Owner-selected initial AI provider defaults.
///
/// This file contains public configuration identifiers only.
/// Never add API keys, passwords, tokens, or other secrets here.
class AiProviderDefaults {
  AiProviderDefaults._();

  static const String defaultProviderId = 'gemini';
  static const String requestedDefaultModelId = 'gemini-3.5-flash-lite';

  /// False until a secure server-side provider connection is implemented
  /// and the exact model ID has been verified against provider metadata.
  static const bool providerConnectionConfigured = false;

  /// This policy must remain enabled. AI code must never override it.
  static const bool ownerApprovalRequired = true;
}
