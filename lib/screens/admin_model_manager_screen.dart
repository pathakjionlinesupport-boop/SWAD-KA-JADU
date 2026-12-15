import 'package:flutter/material.dart';
import '../ai/ai_provider_defaults.dart';
import '../theme/app_theme.dart';

class AdminModelManagerScreen extends StatelessWidget {
  const AdminModelManagerScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI MODEL MANAGER')),
    body: ListView(padding: const EdgeInsets.all(16), children: const [
      Card(child: Padding(padding: EdgeInsets.all(18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.verified_rounded, color: AppTheme.emerald, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('मालिक द्वारा चुना गया डिफॉल्ट मॉडल', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.forest))),
          ]),
          SizedBox(height: 18),
          Text('Gemini', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
          SizedBox(height: 4),
          Text(AiProviderDefaults.requestedDefaultModelId, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.forest)),
          SizedBox(height: 12),
          Chip(avatar: Icon(Icons.push_pin, size: 17), label: Text('एकमात्र डिफॉल्ट मॉडल')),
          SizedBox(height: 12),
          Text('फिलहाल किसी दूसरे मॉडल को जोड़ने, चुनने या अपने-आप बदलने का विकल्प बंद रखा गया है।', style: TextStyle(height: 1.45)),
          SizedBox(height: 10),
          Text('मॉडल ID मालिक द्वारा सत्यापित है। वास्तविक AI अनुरोध के लिए API Key कॉन्फ़िगर करनी होगी।', style: TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.45)),
        ],
      ))),
    ]),
  );
}
