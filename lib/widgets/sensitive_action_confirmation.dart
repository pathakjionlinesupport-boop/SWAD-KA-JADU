import 'package:flutter/material.dart';
import '../services/owner_security_service.dart';

class SensitiveActionConfirmation {
  static Future<bool> request(BuildContext context, {required String reason}) async {
    final controller = TextEditingController();
    var busy = false;
    String? error;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setState) => AlertDialog(
        title: const Text('PIN + Fingerprint पुष्टि'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(reason),
          const SizedBox(height: 12),
          TextField(
            controller: controller, obscureText: true, keyboardType: TextInputType.number,
            maxLength: 12, decoration: const InputDecoration(labelText: 'Admin PIN', counterText: ''),
          ),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 6),
          const Text('पहले PIN सत्यापन होगा, फिर डिवाइस fingerprint/biometric। दोनों में से कोई भी विफल हुआ तो कार्रवाई नहीं होगी।', style: TextStyle(fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
          FilledButton(
            onPressed: busy ? null : () async {
              setState(() { busy = true; error = null; });
              try {
                await OwnerSecurityService.instance.verifyPin(controller.text);
                await OwnerSecurityService.instance.confirmSensitiveAction();
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (e) {
                if (dialogContext.mounted) setState(() { busy = false; error = 'सत्यापन विफल: $e'; });
              }
            },
            child: Text(busy ? 'सत्यापन…' : 'सत्यापित करें'),
          ),
        ],
      )),
    );
    controller.dispose();
    return result == true;
  }
}
