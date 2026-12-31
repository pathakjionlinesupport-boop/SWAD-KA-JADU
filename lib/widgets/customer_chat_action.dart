import 'package:flutter/material.dart';
import '../screens/customer_extra_screens.dart';
import '../utils/service_localization.dart';

/// Opens the one existing Gemini customer-support conversation.
class CustomerChatAction extends StatelessWidget {
  const CustomerChatAction({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: serviceText(context, 'ग्राहक सहायता'),
    icon: const Icon(Icons.chat_bubble_rounded),
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CustomerSupportScreen()),
    ),
  );
}
