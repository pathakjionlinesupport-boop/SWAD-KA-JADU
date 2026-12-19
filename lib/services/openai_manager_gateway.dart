import 'dart:convert';
import 'package:http/http.dart' as http;
import '../ai/ai_provider_registry.dart';

/// Fail-closed placeholder for a future OpenAI manager connection.
///
/// The OpenAI secret must live on a trusted server, never in the APK,
/// Flutter assets, source control, or Android client storage. This class
/// intentionally makes no network request while the provider is disabled.
class OpenAiManagerGateway {
  OpenAiManagerGateway._();

  static final OpenAiManagerGateway instance = OpenAiManagerGateway._();

  Future<String> sendManagerMessage(String prompt) async {
    if (!AiProviderRegistry.openAiEnabled ||
        !AiProviderRegistry.openAiGatewayConfigured) {
      throw StateError(
        'OpenAI मैनेजर अभी बंद है। इसे चालू करने से पहले सुरक्षित सर्वर-कनेक्शन और मालिक की अनुमति आवश्यक है।',
      );
    }

    // Deliberately fail closed until a reviewed HTTPS gateway URL and
    // authenticated server contract are supplied. No API key is accepted
    // by this Android-side class.
    throw StateError(
      'OpenAI का सुरक्षित सर्वर-पता अभी निर्धारित नहीं है। कोई अनुरोध नहीं भेजा गया।',
    );
  }

  /// Reserved request contract for the future authenticated gateway.
  /// Kept here so the app and server can agree on a stable message shape.
  Map<String, dynamic> buildGatewayRequest(String prompt) => {
        'provider': 'openai',
        'role': 'owner_manager',
        'message': prompt,
        'requireOwnerApprovalForChanges': true,
        'allowDirectAppMutation': false,
      };
}
