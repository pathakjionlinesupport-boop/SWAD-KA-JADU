import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AdminSmartManualGuideScreen extends StatefulWidget {
  const AdminSmartManualGuideScreen({super.key});

  @override
  State<AdminSmartManualGuideScreen> createState() => _AdminSmartManualGuideScreenState();
}

class _AdminSmartManualGuideScreenState extends State<AdminSmartManualGuideScreen> {
  final _search = TextEditingController();
  late Future<List<_GuideSection>> _sections = _load();

  Future<List<_GuideSection>> _load() async {
    final source = await rootBundle.loadString('assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL.md');
    final sections = <_GuideSection>[];
    String title = 'परिचय';
    final buffer = StringBuffer();
    for (final line in source.split('\n')) {
      if (line.startsWith('## ') || line.startsWith('### ')) {
        if (buffer.isNotEmpty) sections.add(_GuideSection(title, buffer.toString().trim()));
        title = line.replaceFirst(RegExp(r'^#{2,3}\s+'), '').trim();
        buffer.clear();
      } else if (!line.startsWith('# ')) {
        buffer.writeln(line);
      }
    }
    if (buffer.isNotEmpty) sections.add(_GuideSection(title, buffer.toString().trim()));
    return sections;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Smart Manual Guide')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'काम या सुविधा खोजें…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty ? null : IconButton(
              onPressed: () { _search.clear(); setState(() {}); },
              icon: const Icon(Icons.close_rounded),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      Expanded(child: FutureBuilder<List<_GuideSection>>(
        future: _sections,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('गाइड नहीं खुली: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final query = _search.text.trim().toLowerCase();
          final visible = snapshot.data!.where((section) =>
            query.isEmpty || ('${section.title}\n${section.body}').toLowerCase().contains(query)
          ).toList();
          if (visible.isEmpty) return const Center(child: Text('इस खोज से जुड़ा काम गाइड में नहीं मिला।'));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
            itemCount: visible.length,
            itemBuilder: (context, index) {
              final section = visible[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  key: PageStorageKey(section.title),
                  title: Text(section.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [SelectableText(section.body, style: const TextStyle(height: 1.45))],
                ),
              );
            },
          );
        },
      )),
    ]),
  );
}

class _GuideSection {
  const _GuideSection(this.title, this.body);
  final String title;
  final String body;
}
