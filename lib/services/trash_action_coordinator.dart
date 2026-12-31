import 'package:flutter/material.dart';
import '../services/firestore_trash_service.dart';
import '../widgets/sensitive_action_confirmation.dart';
import '../utils/service_localization.dart';

class TrashActionCoordinator {
  static Future<bool> move({
    required BuildContext context,
    required String collection,
    required String id,
    required String displayName,
  }) async {
    try {
      final preview = await FirestoreTrashService.instance.preview(collection, id);
      if (!preview.linkedCountComplete) {
        throw StateError(serviceText(context, 'जुड़े रिकॉर्ड की पूरी संख्या सत्यापित नहीं हो सकी; सुरक्षा के लिए Delete रोक दिया गया।'));
      }
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(serviceText(dialogContext, 'कूड़ादान में भेजें?')),
          content: Text(
            '$displayName\n\nस्रोत: $collection\nID: $id\nजुड़े रिकॉर्ड: ${preview.linkedCount}\n\nरिकॉर्ड 30 दिन तक Restore किया जा सकेगा। इसके बाद server-side TTL इसे स्थायी रूप से मिटाएगा।',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(serviceText(dialogContext, 'रद्द'))),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(serviceText(dialogContext, 'आगे बढ़ें'))),
          ],
        ),
      );
      if (accepted != true || !context.mounted) return false;
      final pin = await SensitiveActionConfirmation.request(
        context,
        reason: 'महत्वपूर्ण रिकॉर्ड "$displayName" को Trash में भेजने की अनुमति दें।',
      );
      if (pin == null || !context.mounted) return false;
      await FirestoreTrashService.instance.moveToTrash(preview, pin: pin);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'रिकॉर्ड 30 दिन के लिए कूड़ादान में सुरक्षित है।'))));
      return true;
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${serviceText(context, 'कूड़ादान में नहीं भेजा गया:')} $error')));
      return false;
    }
  }
}
