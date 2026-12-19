/// Central registry for owner/admin AI providers.
/// Gemini remains the active provider. OpenAI is reserved but deliberately
/// disabled until a trusted server gateway and owner approval are configured.
enum AiProviderId { gemini, openAi }

class AiProviderInfo {
  const AiProviderInfo({
    required this.id,
    required this.displayName,
    required this.isDefault,
    required this.isEnabled,
    required this.requiresSecureServer,
    required this.statusMessage,
  });

  final AiProviderId id;
  final String displayName;
  final bool isDefault;
  final bool isEnabled;
  final bool requiresSecureServer;
  final String statusMessage;
}

class AiProviderRegistry {
  AiProviderRegistry._();

  static const AiProviderId defaultProvider = AiProviderId.gemini;

  // OpenAI is a reserved connection slot, not an active integration.
  // Never place an OpenAI API key in the Android app or its source code.
  static const bool openAiEnabled = false;
  static const bool openAiGatewayConfigured = false;

  static const List<AiProviderInfo> providers = [
    AiProviderInfo(
      id: AiProviderId.gemini,
      displayName: 'Gemini',
      isDefault: true,
      isEnabled: true,
      requiresSecureServer: false,
      statusMessage: 'मौजूदा Gemini व्यवस्था यथावत है।',
    ),
    AiProviderInfo(
      id: AiProviderId.openAi,
      displayName: 'OpenAI',
      isDefault: false,
      isEnabled: openAiEnabled,
      requiresSecureServer: true,
      statusMessage: 'भविष्य के सुरक्षित सर्वर-कनेक्शन के लिए स्थान तैयार है; अभी बंद है।',
    ),
  ];

  static AiProviderInfo get openAi => providers.firstWhere(
        (provider) => provider.id == AiProviderId.openAi,
      );
}
