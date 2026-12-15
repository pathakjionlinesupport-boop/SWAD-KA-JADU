/// Owner-selected AI provider defaults.
/// Public model identifiers only; never place API secrets in this file.
class AiProviderDefaults {
  AiProviderDefaults._();

  static const String defaultProviderId = 'gemini';
  static const String requestedDefaultModelId = 'gemini-3.5-flash-lite';

  /// Model ID has been verified by the owner. This flag remains false until
  /// the app has a secure, working provider connection.
  static const bool providerConnectionConfigured = false;

  /// AI-proposed application changes always require explicit owner approval.
  static const bool ownerApprovalRequired = true;
}
