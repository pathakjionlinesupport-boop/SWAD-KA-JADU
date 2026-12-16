import 'package:flutter/material.dart';
import '../ai/ai_provider_defaults.dart';
import '../ai/free_open_source_catalog.dart';
import '../theme/app_theme.dart';

class AdminModelManagerScreen extends StatefulWidget {
  const AdminModelManagerScreen({super.key});

  @override
  State<AdminModelManagerScreen> createState() => _AdminModelManagerScreenState();
}

class _AdminModelManagerScreenState extends State<AdminModelManagerScreen> {
  String _selectedOptionId = 'llama-cpp';

  @override
  Widget build(BuildContext context) {
    final selected = FreeOpenSourceAiCatalog.byId(_selectedOptionId)!;
    return Scaffold(
      appBar: AppBar(title: const Text('AI MODEL MANAGER')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.lock_rounded, color: AppTheme.emerald, size: 26),
                    SizedBox(width: 9),
                    Expanded(child: Text('स्थायी FREE + OPEN-SOURCE नियम', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.forest))),
                  ]),
                  const SizedBox(height: 10),
                  const Text(
                    'इस ऐप में Paid Subscription, Paid API, Paid Plugin या अनिवार्य भुगतान वाला टूल नहीं जोड़ा जाएगा। प्राथमिकता Open Source और Offline AI को है।',
                    style: TextStyle(height: 1.45),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Gemini केवल तब तक रहेगा जब तक उसका उपयोग बिना भुगतान के हो। Free quota खत्म हो या भुगतान माँगा जाए तो कोई paid request नहीं भेजी जाएगी।',
                    style: TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('AI / OFFLINE TOOL CATALOG', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.forest)),
                  const SizedBox(height: 8),
                  const Text('आगे उपयोग के लिए पहले से सूचीबद्ध मुफ्त और ओपन-सोर्स विकल्प। सूची में होना चालू या डाउनलोडेड होने का प्रमाण नहीं है।', style: TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedOptionId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'विकल्प देखें'),
                    items: FreeOpenSourceAiCatalog.options.map((option) => DropdownMenuItem(
                      value: option.id,
                      child: Text(option.name, overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedOptionId = value);
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(selected.kind, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  const SizedBox(height: 4),
                  Text(selected.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.forest)),
                  if (selected.modelSize != null) ...[
                    const SizedBox(height: 4),
                    Text(selected.modelSize!, style: const TextStyle(fontSize: 12)),
                  ],
                  const SizedBox(height: 8),
                  Text('लाइसेंस: ${selected.license}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(selected.description, style: const TextStyle(height: 1.4)),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(10)),
                    child: Text(selected.status, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('मौजूदा कनेक्शन', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.forest)),
                  SizedBox(height: 8),
                  Text('Gemini · gemini-3.5-flash-lite', style: TextStyle(fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('यह वर्तमान integration है। नीचे दिए गए offline विकल्प अभी केवल catalog में हैं; उन्हें live AI के रूप में चुनना अभी संभव नहीं है।', style: TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.4)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
