/// Owner-selected AI provider defaults.
/// Public model identifiers only; never place API secrets in this file.
class AiProviderDefaults {
  AiProviderDefaults._();

  static const String defaultProviderId = 'gemini';
  static const String requestedDefaultModelId = 'gemini-3.5-flash-lite';

  /// Permanent owner policy: no paid subscriptions, APIs, plugins or tools.
  static const bool paidToolsAllowed = false;
  static const bool paidSubscriptionsAllowed = false;
  static const bool preferOpenSource = false;
  static const bool preferOfflineAi = false;
  static const bool existingGeminiAllowedOnlyAtZeroCost = true;

  /// The owner has tested the Gemini connection on their device.
  /// The API key itself remains in Android Secure Storage.
  static const bool providerConnectionConfigured = false;

  /// Routine, reversible app maintenance is delegated to Gemini.
  static const int routineAutonomyPercent = 95;
  static const bool routineChangesMayProceedWithoutApproval = true;

  /// Owner approval is mandatory for high-impact or protected operations.
  static const bool highImpactApprovalRequired = true;
  static const bool protectedSecurityChangesOwnerOnly = true;

  /// Backward-compatible legacy flag: interpreted as approval for sensitive
  /// changes only, not ordinary maintenance.
  static const bool ownerApprovalRequired = true;
}
