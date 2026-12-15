import 'package:flutter/material.dart';
import '../ai/ai_provider_defaults.dart';
import '../theme/app_theme.dart';

/// The owner requested one fixed default model for the current development phase.
class AdminModelManagerScreen extends StatelessWidget {
  const AdminModelManagerScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI MODEL MANAGER')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.verified_rounded, color: AppTheme.emerald, size: 28),
                    SizedBox(width: 10),
                    Expanded(child: Text('मालिक द्वारा चुना गया डिफॉल्ट मॉडल', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.forest))),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('Gemini', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                const SizedBox(height: 4),
                Text(AiProviderDefaults.requestedDefaultModelId, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.forest)),
                const SizedBox(height: 12),
                const Chip(avatar: Icon(Icons.push_pin, size: 17), label: Text('एकमात्र डिफॉल्ट मॉडल')),
                const SizedBox(height: 12),
                const Text('फिलहाल किसी दूसरे मॉडल को जोड़ने, चुनने या अपने-आप बदलने का विकल्प बंद रखा गया है।', style: TextStyle(height: 1.45)),
                const SizedBox(height: 10),
                const Text('मॉडल ID मालिक द्वारा सत्यापित है। ऐप में वास्तविक AI अनुरोध तभी चलेंगे जब सुरक्षित API कनेक्शन कॉन्फ़िगर होगा। API key को ऐप के कोड में नहीं रखा जाएगा।', style: TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.45)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
