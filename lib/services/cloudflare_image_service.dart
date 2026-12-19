import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Calls the authenticated Cloudflare Workers AI image endpoint.
class CloudflareImageService {
  CloudflareImageService._();

  static const endpoint =
      'https://swad-ka-jadu-image-ai.pathakjionlinesupport.workers.dev/';

  static Future<String> generate(String prompt) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('AI फोटो बनाने से पहले एडमिन लॉगिन करें।');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Firebase लॉगिन टोकन उपलब्ध नहीं है। दोबारा लॉगिन करें।');
    }

    final response = await http
        .post(
          Uri.parse(endpoint),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'prompt': prompt.trim()}),
        )
        .timeout(const Duration(minutes: 3));

    Map<String, dynamic> payload;
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw HttpException('AI सर्वर से सही जवाब नहीं मिला (${response.statusCode})।');
    }
    if (response.statusCode != 200) {
      throw HttpException(
        (payload['error'] ?? 'AI फोटो नहीं बन पाई').toString(),
      );
    }

    final encoded = payload['image'];
    if (encoded is! String || encoded.isEmpty) {
      throw const FormatException('AI सर्वर ने इमेज नहीं भेजी।');
    }
    final bytes = base64Decode(encoded);
    final directory = await getApplicationDocumentsDirectory();
    final output = Directory('${directory.path}/swad_ai_images');
    await output.create(recursive: true);
    final file = File(
      '${output.path}/ai_dish_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
