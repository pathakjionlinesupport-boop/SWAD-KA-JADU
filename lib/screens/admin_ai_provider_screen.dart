import 'package:flutter/material.dart';
import '../ai/ai_provider_defaults.dart';
import '../services/admin_worker_client.dart';
import '../services/gemini_api_service.dart';
import '../widgets/brand_identity.dart';

class AdminAiProviderScreen extends StatefulWidget {
  const AdminAiProviderScreen({super.key});
  @override
  State<AdminAiProviderScreen> createState() => _AdminAiProviderScreenState();
}

class _AdminAiProviderScreenState extends State<AdminAiProviderScreen> {
  bool _checking = false;
  String _status = 'अभी वास्तविक AI जाँच नहीं हुई।';

  Future<void> _check() async {
    if (_checking) return;
    setState(() { _checking = true; _status = 'Worker और AI से सुरक्षित जाँच चल रही है…'; });
    try {
      final answer = await GeminiApiService.instance.sendTextOnlyMessage(
        'यह केवल कनेक्शन जाँच है। कोई कार्रवाई न करें। जवाब में केवल: कनेक्शन सफल',
        maxOutputTokens: 24,
      );
      if (!mounted) return;
      setState(() => _status = answer.trim().isEmpty
          ? 'Worker ने खाली जवाब दिया। AI जाँच सफल नहीं हुई।'
          : 'सफल: Worker से AI का वास्तविक जवाब मिला। API Key और मॉडल ने अनुरोध स्वीकार किया।');
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'जाँच विफल: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workerConfigured = AdminWorkerClient.instance.isConfigured;
    final provider = AiProviderDefaults.defaultProviderId == 'gemini'
        ? 'Google Gemini' : AiProviderDefaults.defaultProviderId;
    return Scaffold(
      appBar: AppBar(title: Row(children: [
        BrandEmblem(size: 30), const SizedBox(width: 9),
        const Expanded(child: Text('AI PROVIDER')),
      ])),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('अभी चुना हुआ AI', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            const SizedBox(height: 8),
            Text(provider, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('मॉडल'),
            SelectableText(AiProviderDefaults.requestedDefaultModelId,
              style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text('Worker कनेक्शन: ${workerConfigured ? 'चालू — सुरक्षित URL Build में सेट है' : 'बंद — Worker URL Build में सेट नहीं है'}'),
            const SizedBox(height: 6),
            const Text('यह URL की स्थिति है। असली API Key और मॉडल की उपलब्धता नीचे “AI की जाँच करें” दबाने पर ही प्रमाणित होगी।'),
          ],
        ))),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('वास्तविक कनेक्शन जाँच', style: TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(_status),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: _checking ? null : _check,
              icon: _checking
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.health_and_safety_rounded),
              label: Text(_checking ? 'जाँच चल रही है…' : 'AI की जाँच करें'),
            )),
          ],
        ))),
        const Card(child: Padding(padding: EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AI बदलने का सुरक्षित तरीका', style: TextStyle(fontWeight: FontWeight.w900)),
            SizedBox(height: 8),
            Text('1. Smart Chat Box में साफ कमांड दें कि Gemini की जगह कौन-सा AI और कौन-सा मॉडल चाहिए।'),
            SizedBox(height: 5),
            Text('2. कोड या कॉन्फ़िगरेशन बदलने का प्रस्ताव Smart Draft Box में Draft के रूप में आएगा। बिना Accept किए AI नहीं बदलेगा।'),
            SizedBox(height: 5),
            Text('3. Draft में जिस नई API Key का सही Secret नाम बताया जाए, वह मालिक खुद GitHub Repository → Settings → Secrets and variables → Actions में जोड़ेगा।'),
            SizedBox(height: 5),
            Text('4. API Key कभी ऐप, चैट, Draft, स्क्रीनशॉट या Diary में न लिखें। Key केवल GitHub Secret में रहेगी और Deploy के समय सुरक्षित Worker Secret में जाएगी।'),
            SizedBox(height: 5),
            Text('5. नया AI तभी चालू मानें जब बदलाव मंजूर/Deploy हो और इस स्क्रीन की जाँच सफल हो।'),
          ],
        ))),
        const SizedBox(height: 8),
        const Text('अभी ऐप में Gemini ही एकमात्र जुड़ा हुआ ऑनलाइन AI Provider है। कोई दूसरा AI अपने-आप उपलब्ध नहीं है।', style: TextStyle(fontSize: 12)),
      ]),
    );
  }
}
