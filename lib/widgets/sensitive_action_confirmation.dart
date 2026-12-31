import 'package:flutter/material.dart';
import '../utils/service_localization.dart';

class SensitiveActionConfirmation {
  static Future<String?> request(BuildContext context, {required String reason}) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(serviceText(dialogContext, 'PIN + Fingerprint पुष्टि')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(reason),
          const SizedBox(height: 12),
          TextField(
            controller: controller, obscureText: true, keyboardType: TextInputType.number,
            maxLength: 12, decoration: const InputDecoration(labelText: serviceText(dialogContext, 'Admin PIN'), counterText: ''),
          ),
          const SizedBox(height: 6),
          Text(serviceText(dialogContext, 'अगले चरण में PIN सत्यापन और डिवाइस fingerprint/biometric दोनों जाँचे जाएँगे। किसी भी जाँच में विफलता पर Delete रुक जाएगा।'), style: TextStyle(fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(serviceText(dialogContext, 'रद्द'))),
          FilledButton(
            onPressed: () {
              if (controller.text.length < 6) return;
              Navigator.pop(dialogContext, controller.text);
            },
            child: Text(serviceText(dialogContext, 'PIN देकर आगे बढ़ें')),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}
