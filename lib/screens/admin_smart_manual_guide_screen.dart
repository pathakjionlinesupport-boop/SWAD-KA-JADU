import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AdminSmartManualGuideScreen extends StatefulWidget {
  const AdminSmartManualGuideScreen({super.key});

  @override
  State<AdminSmartManualGuideScreen> createState() => _AdminSmartManualGuideScreenState();
}

class _AdminSmartManualGuideScreenState extends State<AdminSmartManualGuideScreen> {
  final _search = TextEditingController();
  late Future<List<_GuideSection>> _sections;
  String? _loadedLanguage;

  Future<List<_GuideSection>> _load({required bool english}) async {
    final asset = english
        ? 'assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL_EN.md'
        : 'assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL.md';
    final source = await rootBundle.loadString(asset);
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

  String _titleFor(String title, bool english) {
    if (!english) return title;
    const titles = <String, String>{
      'परिचय': 'Introduction',
      'उद्देश्य और वर्तमान प्लेटफॉर्म नियम': 'Purpose and Current Platform Rules',
      'सात अलग सेवा मॉड्यूल': 'Seven Separate Service Modules',
      'देश, शहर, भाषा और मुद्रा चुनना': 'Choose Country, City, Language and Currency',
      'Smart Chat Box — वर्तमान में समर्थित कमांड': 'Smart Chat Box — Currently Supported Commands',
      'Manual Setting — 10 मुख्य बॉक्स': 'Manual Settings — 10 Main Sections',
      'Draft Box — Accept, Reject और दूसरा विकल्प': 'Draft Box — Accept, Reject and Another Option',
      'Delete, Trash, Restore और सुरक्षा': 'Delete, Trash, Restore and Security',
      'Order Box — देश और भुगतान': 'Order Box — Country and Payments',
      'IDs और डेटा अलगाव': 'IDs and Data Separation',
      'Diary में क्या दर्ज होगा': 'What Must Be Recorded in the Diary',
      'नई सुविधा जोड़ने पर Guide अपडेट नियम': 'Guide Update Rule for New Features',
      '95% Intelligent / 5% Admin operating model': '95% Intelligent / 5% Admin Operating Model',
      'Draft Box contract': 'Draft Box Contract',
      'Intelligent readiness protocol': 'Intelligent Readiness Protocol',
      'Where data is stored': 'Where Data Is Stored',
    };
    return titles[title] ?? title;
  }

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final language = english ? 'en' : 'hi';
    if (_loadedLanguage != language) {
      _loadedLanguage = language;
      _sections = _load(english: english);
    }
    final foreground = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
    appBar: AppBar(title: Text(english ? 'Smart Manual Guide' : 'स्मार्ट मार्गदर्शिका')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: english ? 'Search a task or feature…' : 'काम या सुविधा खोजें…',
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
          if (snapshot.hasError) return Center(child: Text(english ? 'The guide could not be opened: ${snapshot.error}' : 'गाइड नहीं खुली: ${snapshot.error}', style: TextStyle(color: foreground)));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final query = _search.text.trim().toLowerCase();
          final visible = snapshot.data!.where((section) =>
            query.isEmpty || ('${section.title}\n${section.body}').toLowerCase().contains(query)
          ).toList();
          if (visible.isEmpty) return Center(child: Text(english ? 'No matching topic was found in the guide.' : 'इस खोज से जुड़ा काम गाइड में नहीं मिला।', style: TextStyle(color: foreground)));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
            itemCount: visible.length,
            itemBuilder: (context, index) {
              final section = visible[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  key: PageStorageKey(section.title),
                  title: Text(_titleFor(section.title, english), style: TextStyle(fontWeight: FontWeight.w800, color: foreground)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [Padding(padding: const EdgeInsets.only(top: 8), child: Text(section.body, softWrap: true, style: TextStyle(height: 1.45, color: foreground)))],
                ),
              );
            },
          );
        },
      )),
    ]),
  );
}
}

class _GuideSection {
  const _GuideSection(this.title, this.body);
  final String title;
  final String body;
}
