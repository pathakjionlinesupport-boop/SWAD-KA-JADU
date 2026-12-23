import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/app_screen_visibility_store.dart';
import '../theme/app_theme.dart';

class AdminScreenVisibilityScreen extends StatelessWidget {
  const AdminScreenVisibilityScreen({super.key});

  Future<void> _setVisibility(BuildContext context, String id, bool visible) async {
    try {
      await AppScreenVisibilityStore.instance.setScreenVisible(id, visible);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(visible ? 'स्क्रीन ग्राहक ऐप में फिर से दिखाई देगी।' : 'स्क्रीन ग्राहक नेविगेशन से छिपा दी गई।')),
      );
    } on FirebaseException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('सेटिंग सेव नहीं हुई: ${error.message ?? error.code}')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('सेटिंग सेव नहीं हुई: $error')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ग्राहक स्क्रीन दिखाएँ / छिपाएँ')),
    body: StreamBuilder<Set<String>>(
      stream: AppScreenVisibilityStore.instance.watchHiddenScreens(),
      builder: (context, snapshot) {
        final hidden = snapshot.data ?? <String>{};
        final loading = snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.emerald.withOpacity(.09),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.emerald.withOpacity(.25)),
              ),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('सिर्फ छिपाएँ — डिलीट नहीं करें', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                SizedBox(height: 6),
                Text('यहाँ से ग्राहक ऐप के मुख्य टैब छिपेंगे या वापस दिखेंगे। स्क्रीन की फाइल, रिकॉर्ड, ऑर्डर और Firebase डेटा डिलीट नहीं होगा।'),
                SizedBox(height: 8),
                Text('छिपाने का असर: ग्राहक के नीचे वाले नेविगेशन से उस टैब का बटन हटेगा। उस स्क्रीन से जुड़ी नीचे लिखी स्क्रीनें भी उसी प्रवेश से नहीं खुलेंगी। किसी दूसरी जगह सीधा लिंक मौजूद हो तो वह अलग से खुल सकता है।', style: TextStyle(fontSize: 12, height: 1.45)),
              ]),
            ),
            const SizedBox(height: 14),
            if (loading) const LinearProgressIndicator(),
            if (snapshot.hasError)
              const Card(child: Padding(padding: EdgeInsets.all(12), child: Text('स्क्रीन सेटिंग अभी लोड नहीं हुई। इंटरनेट और Firestore नियम जाँचें।'))),
            ...AppScreenVisibilityStore.definitions.map((definition) {
              final isVisible = !hidden.contains(definition.id);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SwitchListTile(
                      value: isVisible,
                      onChanged: definition.canHide && !loading
                          ? (value) => _setVisibility(context, definition.id, value)
                          : null,
                      activeColor: AppTheme.emerald,
                      secondary: Icon(
                        definition.canHide ? (isVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded) : Icons.lock_rounded,
                        color: definition.canHide ? AppTheme.emerald : AppTheme.gold,
                      ),
                      title: Text(definition.title, style: const TextStyle(fontWeight: FontWeight.w900)),
                      subtitle: Text(definition.description),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('इससे प्रभावित स्क्रीन:', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 12)),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: definition.affectedScreens.map((name) => Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(name, style: const TextStyle(fontSize: 10)),
                          )).toList(),
                        ),
                        if (!definition.canHide)
                          Text(definition.lockReason, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
                        if (definition.canHide && !isVisible)
                          const Text('स्थिति: ग्राहक ऐप में छिपी हुई', style: TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.w700, fontSize: 11)),
                      ]),
                    ),
                  ]),
                ),
              );
            }),
            const SizedBox(height: 8),
            const Text('नोट: होम और सेटिंग्स जानबूझकर लॉक हैं। होम ऐप का मुख्य प्रवेश है; सेटिंग्स में सुरक्षा, सहायता, गोपनीयता नीति, अपडेट और लॉगआउट मौजूद हैं।', style: TextStyle(fontSize: 12, height: 1.5)),
          ],
        );
      },
    ),
  );
}
