import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'package:flutter/services.dart';
import '../services/gemini_api_service.dart';
import '../services/ai_command_orchestrator.dart' show AiCommandOrchestrator;
import '../services/admin_draft_store.dart';
import '../services/intelligent_diary_service.dart';
import '../services/platform_catalogue_service.dart';
import '../services/auth_link_inbox.dart';
import '../services/owner_security_service.dart';
import '../ai/ai_provider_defaults.dart';
import '../ai/ai_handover_context.dart';
import '../theme/app_theme.dart';

class AdminGeminiChatScreen extends StatefulWidget {
  final bool embedded;
  AdminGeminiChatScreen({super.key, this.embedded = false});
  @override
  State<AdminGeminiChatScreen> createState() => _AdminGeminiChatScreenState();
}

class _AdminGeminiChatScreenState extends State<AdminGeminiChatScreen> {
  final _input = TextEditingController();
  final _pinInput = TextEditingController();
  StreamSubscription<Uri>? _authLinkSubscription;
  Timer? _buildPollTimer;
  Timer? _dailyResetTimer;
  bool _pinMode = false;
  bool _showPin = false;
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _sending = false;
  bool _loaded = false;
  bool _intelligentReady = false;
  bool _checkingReadiness = false;
  String? _readinessError;
  String get _readyKey => 'seva_sangam_intelligent_ready_${AiHandoverContext.version}_diary_v1';
  static const _storage = FlutterSecureStorage();
  static const _historyKey = 'swad_admin_chat_history_v1';
  static const _historyArchivePrefix = 'swad_admin_chat_archive_v1_';
  Future<void> _writes = Future<void>.value();

  @override
  void initState() {
    super.initState();
    OwnerSecurityService.instance.purgeLegacyLocalPin();
    AuthLinkInbox.instance.initialize();
    _authLinkSubscription = AuthLinkInbox.instance.links.listen(_handleUnlockLink);
    final pendingLink = AuthLinkInbox.instance.takePending();
    if (pendingLink != null) WidgetsBinding.instance.addPostFrameCallback((_) => _handleUnlockLink(pendingLink));
    _scheduleDailyClear();
    _loadHistory().then((_) => _initializeIntelligent());
    _startBuildPolling();
  }

  void _scheduleDailyClear() {
    _dailyResetTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _dailyResetTimer = Timer(nextMidnight.difference(now), () async {
      if (!mounted) return;
      final previousSession = jsonEncode(_messages);
      if (_messages.isNotEmpty) {
        final archiveKey = '$_historyArchivePrefix${DateTime.now().microsecondsSinceEpoch}';
        try {
          await _storage.write(key: archiveKey, value: previousSession);
        } catch (_) {
          // Keep the live chat clear even if archive storage is unavailable.
        }
      }
      await _storage.delete(key: _historyKey);
      if (!mounted) return;
      setState(_messages.clear);
      _scheduleDailyClear();
    });
  }

  bool _isUserOrAnswer(Map<String, String> item) {
    final role = item['role'];
    if (role == 'user') return true;
    if (role != 'model') return false;
    final value = (item['text'] ?? '').trim();
    if (value.isEmpty || value == 'I AM READY') return false;
    return !RegExp(r'(Build\s*#\d+|GitHub Build|PIN और device जाँच|कमांड पूरी नहीं हुई|कोड बदलाव का कार्ड|Firebase ईमेल सत्यापन|Rollback workflow|काम सूची में बदलाव|जिम्मेदारी बदल दी गई|फाइल फिर खोल दी गई|ड्राफ्ट बॉक्स में सुरक्षित है)', caseSensitive: false).hasMatch(value);
  }

  Future<void> _loadHistory() async {
    try {
      final raw = await _storage.read(key: _historyKey);
      if (raw != null && raw.trim().isNotEmpty && raw.trim() != '[]') {
        // Archive the previous session separately; never repopulate the live Chat Box.
        final archiveKey = '$_historyArchivePrefix${DateTime.now().microsecondsSinceEpoch}';
        await _storage.write(key: archiveKey, value: raw);
      }
      await _storage.delete(key: _historyKey);
      if (!mounted) return;
      setState(() {
        _messages.clear();
        _loaded = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _messages.clear();
          _loaded = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('पुराना चैट सत्र अलग सुरक्षित नहीं हो सका; वर्तमान चैट साफ रखा गया।')),
        );
      }
    }
  }

  Future<void> _initializeIntelligent() async {
    if (!mounted || _checkingReadiness) return;
    setState(() { _checkingReadiness = true; _readinessError = null; });
    try {
      var adminUser = FirebaseAuth.instance.currentUser;
      if (adminUser == null) {
        throw StateError('सत्यापित Admin Firebase सत्र उपलब्ध नहीं है।');
      }
      await adminUser.reload();
      adminUser = FirebaseAuth.instance.currentUser;
      const approvedAdminEmails = {'swadkajaaduindia@gmail.com', 'pathakjionlinesupport@gmail.com'};
      if (adminUser == null || !adminUser.emailVerified ||
          !approvedAdminEmails.contains(adminUser.email?.trim().toLowerCase())) {
        throw StateError('सत्यापित स्वामी Gmail सत्र उपलब्ध नहीं है।');
      }
      await adminUser.getIdToken(true);
      final rulebookSnapshot = await FirebaseFirestore.instance
          .collection('adminAiGovernance').doc('current').get();
      final rulebookData = rulebookSnapshot.data();
      final rulebookText = rulebookData?['rulesText'];
      final rulebookVersion = (rulebookData?['version'] as num?)?.toInt() ?? 0;
      if (!rulebookSnapshot.exists || rulebookText is! String ||
          rulebookText.trim().length < 100 || rulebookVersion < 1) {
        throw StateError('सुरक्षित Admin नियम किताब उपलब्ध नहीं है या उसका संस्करण शून्य है।');
      }
      if (!await GeminiApiService.instance.hasApiKey()) {
        throw StateError('सुरक्षित Cloudflare Worker अभी ऐप से जुड़ा नहीं है। कोई PIN या API key इस फोन में सेव नहीं होगी।');
      }
      final readinessProof = 'rulebook:$rulebookVersion';
      final saved = await _storage.read(key: _readyKey);
      if (saved == readinessProof) {
        if (mounted) {
          setState(() { _intelligentReady = true; _readinessError = null; });

        }
        return;
      }
final manual = await rootBundle.loadString('assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL.md');
      if (manual.trim().length < 3000) {
        throw StateError('स्थायी Intelligent जानकारी अधूरी या पढ़ने योग्य नहीं है।');
      }
      // A short provider-health probe keeps readiness independent from the
      // user's question and from any old/long saved chat transcript.
      final answer = await GeminiApiService.instance.sendTextOnlyMessage(
        'तैयारी जाँच: केवल ठीक यही उत्तर दें: I AM READY',
        maxOutputTokens: 20,
      );
      if (answer.trim() != 'I AM READY') {
        throw StateError('Intelligent की छोटी तैयारी जाँच पूरी नहीं हुई। मिला जवाब: $answer');
      }
      await _storage.write(key: _readyKey, value: readinessProof);
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Admin chat readiness probe',
          how: 'App startup → fixed short provider-health question; saved chat history excluded',
          why: 'सवाल लिखने की सुविधा को readiness से अलग रखना',
          result: 'Intelligent ने I AM READY की पुष्टि की।',
          status: 'success', workDone: 1, workRemaining: 0, actor: 'Intelligent');
      } catch (_) {}
      if (!mounted) return;
      setState(() { _intelligentReady = true; _readinessError = null; });
} catch (error) {
      if (mounted) {
        setState(() {
          _intelligentReady = false;
          _readinessError = error.toString().replaceFirst('Bad state: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _checkingReadiness = false);
    }
  }

  void _saveHistory() {
    // Chat Box is a session-only surface. Prior sessions are archived on open.
    _writes = _writes.then((_) => _storage.delete(key: _historyKey)).catchError((Object error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('चैट बॉक्स साफ नहीं किया जा सका।')),
        );
      }
    });
  }


  Future<Map<String, dynamic>> _readOnlyAppContext() async {
    final missing = <String>[];
    final context = <String, dynamic>{};
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('adminWorkRegistry').orderBy('updatedAt', descending: true).get();
      final unique = <String, Map<String, dynamic>>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final group = (data['duplicateGroupId'] ?? data['workGroupId'] ?? data['canonicalWorkId'] ?? '').toString().trim();
        final title = (data['title'] ?? '').toString().toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f]+'), ' ').trim();
        final key = group.isNotEmpty ? 'group:' + group : (title.isEmpty ? 'record:' + doc.id : 'title:' + title);
        unique.putIfAbsent(key, () => data);
      }
      final tasks = unique.values.toList();
      final done = tasks.where((d) => d['status'] == 'done' &&
          d['evidence'] is String && (d['evidence'] as String).trim().isNotEmpty).length;
      context['काम की सूची'] = {
        'कुल अलग-अलग काम': tasks.length,
        'पूरे': done,
        'बाकी': tasks.length - done,
        'स्थिति': {
          'चल रहे': tasks.where((d) => d['status'] == 'running').length,
          'आधे': tasks.where((d) => d['status'] == 'partial').length,
          'अटके': tasks.where((d) => d['status'] == 'blocked').length,
          'बाकी शुरू नहीं हुए': tasks.where((d) => !['done', 'running', 'partial', 'blocked'].contains(d['status'])).length,
        },
        'काम': snapshot.docs.map((doc) {
          final d = doc.data();
          return {
            'पहचान': doc.id,
            'नाम': (d['titleHi'] ?? d['simpleTitle'] ?? d['title'] ?? 'काम').toString(),
            'जिम्मेदार': (d['owner'] ?? 'Admin').toString(),
            'स्थिति': (d['status'] ?? 'pending').toString(),
            'फाइल खुली': d['fileOpen'] == true,
            'प्रगति प्रतिशत': (d['progressPercent'] as num?)?.toInt() ?? 0,
            'प्रगति विवरण': (d['progressNote'] ?? '').toString(),
          };
        }).toList(),
      };
    } catch (e) { missing.add('काम की सूची: ' + e.toString()); }
    try {
      final entries = await IntelligentDiaryService.instance.readRecent(limit: 100);
      final managerReports = entries.where((entry) {
        final action = (entry['action'] ?? '').toString().toLowerCase();
        return action.contains('manager handover') || action.contains('github build') ||
            action.contains('work-file action') || action.contains('code draft');
      }).take(30).map((entry) => {
        'कब': (entry['createdAt'] ?? entry['createdAtLocal'] ?? 'समय दर्ज नहीं').toString(),
        'किसने': (entry['who'] ?? 'एजेंट').toString(),
        'काम': (entry['action'] ?? 'विवरण नहीं').toString(),
        'क्यों': (entry['why'] ?? '').toString(),
        'स्थिति': (entry['status'] ?? 'दर्ज नहीं').toString(),
        'नतीजा': (entry['result'] ?? 'दर्ज नहीं').toString(),
        'हवाला': entry['details'] is Map ? entry['details'] : const <String, dynamic>{},
      }).toList();
      context['जेमिनी मैनेजर के लिए काम और Build रिपोर्टें'] = managerReports;
    } catch (e) { missing.add('डायरी: ' + e.toString()); }
    try {
      final services = await PlatformCatalogueService.instance.watchServices()
          .first.timeout(const Duration(seconds: 12));
      context['सेवाएँ'] = {
        'कुल': services.length,
        'नाम': services.map((s) => s.name).toList(),
        'स्थिति': services.map((s) => s.name + ': ' + (s.enabled ? 'चालू' : 'बंद')).toList(),
      };
    } catch (e) { missing.add('सेवाएँ: ' + e.toString()); }
    context['पढ़ने में असमर्थ'] = missing;
    context['सख्त सीमा'] = 'यह जानकारी केवल पढ़ी गई है। किसी सूची, डायरी, सेवा या सेटिंग में कोई बदलाव नहीं किया गया।';
    return context;
  }

  Future<void> _createActualDraftCard(String answer) async {
    final now = DateTime.now();
    final date = now.day.toString().padLeft(2, '0') + '-' +
        now.month.toString().padLeft(2, '0') + '-' + now.year.toString();
    final cleanAnswer = answer
        .replaceAll(RegExp(r'\[\[WORK_ACTION:.*?\]\]', dotAll: true), '')
        .replaceAll(RegExp(r'(?:lib|assets|cloudflare|test)/[^\s]+'), '')
        .trim();
    if (cleanAnswer.isEmpty) throw StateError('जेमिनी का असली जवाब खाली है; खाली कार्ड नहीं बनाया गया।');
    await AdminDraftStore.instance.add(AdminDraft(
      id: 'gemini_answer_' + now.microsecondsSinceEpoch.toString(),
      title: 'जेमिनी का जवाब — ' + date,
      details: cleanAnswer,
      category: 'ऐप जानकारी',
      cost: 'कोई खर्च नहीं',
      costType: 'मुफ्त',
      createdAt: now,
      status: 'pending',
      agentName: 'जेमिनी',
    ));
  }

  String _workOwner(String raw) {
    final value = raw.trim().toLowerCase();
    if (value == 'admin' || value == 'एडमिन') return 'Admin';
    if (value == 'gemini' || value == 'जेमिनी') return 'Gemini';
    if (value == 'razia' || value == 'रजिया') return 'रजिया';
    throw StateError('जिम्मेदार का नाम केवल एडमिन, जेमिनी या रजिया हो सकता है।');
  }

  String _workActionText(String action, String title) {
    final name = title.isEmpty ? 'काम' : title;
    switch (action) {
      case 'create': return 'नया काम “$name” सूची में जोड़ दिया गया है।';
      case 'open': return '“$name” की वही फाइल खोल दी गई है।';
      case 'close': return '“$name” की फाइल बंद कर दी गई है। काम अधूरा सुरक्षित है।';
      case 'complete': return '“$name” पर हरा टिक लगा दिया गया है।';
      case 'reopen': return '“$name” की वही फाइल फिर खोल दी गई है और हरा टिक हट गया है।';
      case 'uncomplete': return '“$name” फिर अधूरा दर्ज है; हरा टिक हट गया है।';
      case 'progress': return '“$name” की प्रगति सुरक्षित कर दी गई है।';
      case 'assign': return '“$name” की जिम्मेदारी बदल दी गई है।';
      default: return 'काम की जानकारी सुरक्षित कर दी गई है।';
    }
  }

  Future<String> _executeGeminiWorkAction(Map<String, dynamic> action) async {
    final db = FirebaseFirestore.instance;
    final collection = db.collection('adminWorkRegistry');
    final kind = (action['action'] ?? '').toString().trim().toLowerCase();
    final title = (action['title'] ?? '').toString().trim();
    final taskId = (action['taskId'] ?? '').toString().trim();
    const allowed = {'create','open','close','complete','reopen','uncomplete','progress','assign'};
    if (!allowed.contains(kind)) throw StateError('यह काम करने का आदेश पहचाना नहीं गया।');
    if (kind == 'create') {
      if (title.isEmpty || title.length > 140) throw StateError('नए काम का साफ नाम जरूरी है।');
      final owner = _workOwner((action['owner'] ?? 'Gemini').toString());
      final existing = await collection.get();
      final normalized = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f]+'), ' ').trim();
      final duplicate = existing.docs.where((doc) {
        final d = doc.data();
        final old = (d['titleHi'] ?? d['simpleTitle'] ?? d['title'] ?? '').toString()
            .toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f]+'), ' ').trim();
        return old == normalized;
      });
      if (duplicate.isNotEmpty) throw StateError('इसी नाम का काम पहले से सूची में है। नया दोहरा काम नहीं जोड़ा।');
      final ref = collection.doc();
      final now = Timestamp.now();
      await ref.set({
        'title': title, 'titleHi': title, 'simpleTitle': title,
        'detailsHi': (action['details'] ?? '').toString().trim(),
        'owner': owner, 'status': 'pending', 'priority': 'medium',
        'fileOpen': false, 'progressPercent': 0, 'progressNote': '',
        'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
        'fileHistory': [{'action':'बनाई गई','at':now,'by':'Gemini','reason':(action['reason'] ?? 'नई जिम्मेदारी दर्ज की गई').toString()}],
      });
      return _workActionText(kind, title);
    }

    final all = await collection.get();
    QueryDocumentSnapshot<Map<String, dynamic>>? selected;
    if (taskId.isNotEmpty) {
      for (final doc in all.docs) { if (doc.id == taskId) { selected = doc; break; } }
    } else if (title.isNotEmpty) {
      final needle = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f]+'), ' ').trim();
      final matches = all.docs.where((doc) {
        final d = doc.data();
        final value = (d['titleHi'] ?? d['simpleTitle'] ?? d['title'] ?? '').toString()
            .toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f]+'), ' ').trim();
        return value == needle || value.contains(needle) || needle.contains(value);
      }).toList();
      if (matches.length == 1) selected = matches.single;
      if (matches.length > 1) throw StateError('इस नाम से कई काम मिले। सूची में सही नाम स्पष्ट करें।');
    }
    if (selected == null) throw StateError('जिस काम की बात हुई है, वह सूची में नहीं मिला।');
    final ref = selected.reference;
    final control = db.collection('adminWorkRegistryControl').doc('current');
    final reason = (action['reason'] ?? 'जेमिनी के आदेश से').toString().trim();
    final note = (action['note'] ?? action['details'] ?? '').toString().trim();
    final now = Timestamp.now();
    final titleForMessage = (selected.data()['titleHi'] ?? selected.data()['simpleTitle'] ?? selected.data()['title'] ?? title).toString();

    if (kind == 'assign') {
      final owner = _workOwner((action['owner'] ?? '').toString());
      await db.runTransaction((tx) async {
        final current = await tx.get(ref);
        if (!current.exists) throw StateError('काम अब सूची में उपलब्ध नहीं है।');
        final d = current.data()!;
        if (d['fileOpen'] == true || d['status'] == 'running') throw StateError('पहले खुली फाइल बंद करें, फिर जिम्मेदार बदलें।');
        final history = List<Map<String,dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e) => Map<String,dynamic>.from(e)));
        history.add({'action':'जिम्मेदारी बदली','at':now,'by':'Gemini','reason':reason,'पुराना जिम्मेदार':(d['owner'] ?? 'Admin').toString(),'नया जिम्मेदार':owner});
        tx.update(ref, {'owner':owner,'fileHistory':history,'updatedAt':FieldValue.serverTimestamp()});
      });
      return _workActionText(kind, titleForMessage);
    }

    final owner = _workOwner((selected.data()['owner'] ?? 'Admin').toString());
    await db.runTransaction((tx) async {
      final lock = await tx.get(control);
      final current = await tx.get(ref);
      if (!current.exists) throw StateError('काम अब सूची में उपलब्ध नहीं है।');
      final d = current.data()!;
      final history = List<Map<String, dynamic>>.from((d['fileHistory'] as List? ?? []).whereType<Map>().map((e) => Map<String,dynamic>.from(e)));
      final active = Map<String, dynamic>.from(lock.data()?['activeTaskIds'] as Map? ?? {});
      final lockedId = (active[owner] ?? '').toString();

      if (kind == 'open' || kind == 'reopen') {
        if (lockedId.isNotEmpty && lockedId != ref.id) throw StateError('$owner के लिए एक काम पहले से खुला है। पहले उसे बंद करें।');
        if (d['fileOpen'] == true && d['status'] == 'running') throw StateError('यह फाइल पहले से खुली है।');
        active[owner] = ref.id;
        history.add({'action':'फाइल खोली','at':now,'by':'Gemini','reason':reason.isEmpty ? 'काम जारी रखने के लिए' : reason,'पुरानी स्थिति':(d['status'] ?? 'pending').toString()});
        tx.set(control, {'activeTaskIds':active,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
        tx.update(ref, {'fileOpen':true,'status':'running','evidence':FieldValue.delete(),'completedAt':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
      } else if (kind == 'close') {
        if (d['fileOpen'] != true || lockedId != ref.id) throw StateError('यह फाइल इस जिम्मेदार के नाम पर खुली नहीं है।');
        final progress = (d['progressPercent'] as num?)?.toInt() ?? 0;
        history.add({'action':'फाइल बंद की','at':now,'by':'Gemini','reason':reason.isEmpty ? 'अभी के लिए काम रोका' : reason,'जुड़ी जानकारी':note});
        active.remove(owner);
        tx.set(control, {'activeTaskIds':active,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
        tx.update(ref, {'fileOpen':false,'status':progress > 0 ? 'partial' : 'pending','progressNote':note.isEmpty ? (d['progressNote'] ?? '') : note,'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
      } else if (kind == 'complete') {
        if (d['fileOpen'] != true || lockedId != ref.id) throw StateError('पूरा करने से पहले इसी जिम्मेदार की फाइल खुली होनी चाहिए।');
        final completion = note.isEmpty ? 'जिम्मेदार ने काम पूरा दर्ज किया।' : note;
        history.add({'action':'काम पूरा किया','at':now,'by':'Gemini','reason':reason,'जुड़ी जानकारी':completion});
        active.remove(owner);
        tx.set(control, {'activeTaskIds':active,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
        tx.update(ref, {'fileOpen':false,'status':'done','progressPercent':100,'progressNote':completion,'evidence':completion,'completedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
      } else if (kind == 'uncomplete') {
        if (lockedId.isNotEmpty && lockedId != ref.id) throw StateError('$owner के लिए दूसरा काम पहले से खुला है।');
        history.add({'action':'पूरा चिह्न हटाकर फिर खोला','at':now,'by':'Gemini','reason':reason,'पिछला सबूत':(d['evidence'] ?? '').toString()});
        active[owner] = ref.id;
        tx.set(control, {'activeTaskIds':active,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
        tx.update(ref, {'fileOpen':true,'status':'running','evidence':FieldValue.delete(),'completedAt':FieldValue.delete(),'updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
      } else if (kind == 'progress') {
        final raw = action['progress'];
        if (raw is! num || raw < 0 || raw > 99) throw StateError('अधूरे काम की प्रगति 0 से 99 के बीच दें।');
        history.add({'action':'प्रगति बदली','at':now,'by':'Gemini','reason':reason,'जुड़ी जानकारी':note,'प्रगति':raw.toInt()});
        tx.update(ref, {'progressPercent':raw.toInt(),'progressNote':note.isEmpty ? (d['progressNote'] ?? '') : note,'status':d['fileOpen']==true?'running':'partial','updatedAt':FieldValue.serverTimestamp(),'fileHistory':history});
      }
    });
    return _workActionText(kind, titleForMessage);
  }

  Future<void> _createGithubCodeDraft(String prompt) async {
    final result = await OwnerSecurityService.instance.prepareGithubDraft(prompt);
    final rawFiles = result['files'];
    if (rawFiles is! List || rawFiles.isEmpty || rawFiles.length > 1) {
      throw StateError('सर्वर से सुरक्षित कोड Draft नहीं मिला।');
    }
    final files = rawFiles.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    if (files.any((file) => file['path'] is! String || file['content'] is! String)) {
      throw StateError('कोड Draft की फाइल जानकारी सही नहीं है।');
    }
    final now = DateTime.now();
    final draftId = 'github_code_' + now.microsecondsSinceEpoch.toString();
    const title = 'जेमिनी का कोड बदलाव';
    final rawDetails = (result['details'] ?? 'जेमिनी ने कोड बदलाव का प्रस्ताव तैयार किया है।').toString();
    final details = rawDetails
        .split(RegExp(r'[\r\n]+'))
        .where((line) => !RegExp(r'(मैनुअल सेटिंग|manual settings?|app settings?|\bJSON\b|\bDart\b|\bAPI\b|\bWorker\b|\bcommit\b|\bbranch\b|\bpath\b)', caseSensitive: false).hasMatch(line))
        .map((line) => line.replaceAll(RegExp(r'(?:lib|assets|cloudflare|test)/[^\s]+'), '').trim())
        .where((line) => line.isNotEmpty)
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final safeDetails = details.isEmpty ? 'जेमिनी ने कोड बदलाव का प्रस्ताव तैयार किया है।' : (details.length > 1200 ? details.substring(0, 1200) : details);
    await AdminDraftStore.instance.add(AdminDraft(
      id: draftId,
      title: title,
      details: safeDetails,
      category: 'कोड बदलाव',
      cost: 'कोई खर्च नहीं',
      costType: 'मुफ्त',
      createdAt: now,
      status: 'pending',
      agentName: 'जेमिनी',
      actionPayload: {'type': 'github_patch', 'files': files},
    ));
    final savedDrafts = await AdminDraftStore.instance.load();
    if (savedDrafts.isEmpty || savedDrafts.last.id != draftId) {
      throw StateError('नया कोड Draft सेव हुआ, लेकिन सबसे नीचे होने की पुष्टि नहीं हुई।');
    }
    await IntelligentDiaryService.instance.record(
      action: 'Gemini code Draft prepared',
      how: 'PIN/code command → Gemini proposal → existing Draft Box → saved record read-back',
      why: title,
      result: 'नया कोड Draft सुरक्षित हुआ; समय और सबसे नीचे की स्थिति पढ़कर सत्यापित हुई।',
      status: 'success', workDone: 1, workRemaining: 1, actor: 'Gemini',
      safeDetails: {'draftId': draftId, 'createdAt': now.toIso8601String(), 'position': 'last'},
    );
  }

  Future<void> _send() async {
    final prompt = _input.text.trim();
    if (prompt.isEmpty || _sending || !_loaded) return;
    if (_pinMode && (!_intelligentReady || _checkingReadiness)) return;
    final pin = _pinInput.text.trim();
    if (_pinMode && !RegExp(r'^\d{6,12}$').hasMatch(pin)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कमांड के लिए 6 से 12 अंकों का PIN भरें।')));
      return;
    }
    _input.clear();
    if (_pinMode) _pinInput.clear();
    setState(() { _messages.add({'role': 'user', 'text': prompt}); _sending = true; });
    _saveHistory();
    _scrollToBottom();
    try {
      if (_pinMode) {
        await OwnerSecurityService.instance.authorizeCommand(pin, prompt);
        final commandId = DateTime.now().microsecondsSinceEpoch.toString();
        final codeRequest = RegExp(r'(कोड.*(बदल|बन|लिख|तैयार)|(?:बदल|बन|लिख).*कोड|github.*(draft|pr|बदल)|code.*(change|draft|edit)|pull request)', caseSensitive: false).hasMatch(prompt);
        if (codeRequest) {
          await _createGithubCodeDraft(prompt);
          await IntelligentDiaryService.instance.record(
            action: 'Manager handover: PIN-authorized Gemini code Draft prepared',
            how: 'PIN + fingerprint authorization → Gemini code proposal → Draft Box save and read-back verification',
            why: 'Admin का स्पष्ट कोड बदलाव आदेश',
            result: 'नया कोड Draft Box में सुरक्षित हुआ और सबसे नीचे पढ़कर सत्यापित किया गया।',
            status: 'success', workDone: 1, workRemaining: 1, actor: 'Gemini',
            safeDetails: {'commandId': commandId, 'draftPosition': 'last', 'createdAt': DateTime.now().toIso8601String()},
          );
        } else {
          final results = await AiCommandOrchestrator.instance.dispatch(commandId: commandId, command: prompt);
          if (results.isEmpty) throw StateError('कमांड से कोई परिणाम नहीं मिला।');
          final result = results.first;
          await IntelligentDiaryService.instance.record(
            action: 'Manager handover: Admin command outcome',
            how: 'PIN और fingerprint से सुरक्षित कमांड; परिणाम डायरी में दर्ज',
            why: 'Admin का स्पष्ट आदेश',
            result: result.success
                ? (result.summary ?? (result.draftId == null ? 'कमांड पूरी हुई।' : 'मंजूरी वाला प्रस्ताव Draft Box में सुरक्षित हुआ।'))
                : ('कमांड पूरी नहीं हुई: ' + (result.error ?? 'अज्ञात त्रुटि')),
            status: result.success ? 'success' : 'failed',
            workDone: result.success ? 1 : 0, workRemaining: result.success ? 0 : 1,
            actor: 'Gemini', safeDetails: {'commandId': commandId, 'draftId': result.draftId},
          );
        }
      } else {
        final codeRequest = RegExp(r'(कोड.*(बदल|बन|लिख|तैयार)|(?:बदल|बन|लिख).*कोड|github.*(draft|pr|बदल)|code.*(change|draft|edit)|pull request)', caseSensitive: false).hasMatch(prompt);
        if (codeRequest) {
          await _createGithubCodeDraft(prompt);
          await IntelligentDiaryService.instance.record(
            action: 'Manager handover: Gemini code Draft prepared',
            how: 'Server-side code draft; GitHub पर Admin Accept से पहले कोई बदलाव नहीं',
            why: 'Admin ने कोड बदलाव का आदेश दिया',
            result: 'कोड प्रस्ताव Draft Box में सुरक्षित हुआ; Admin की अनुमति बाकी है।',
            status: 'pending', workDone: 0, workRemaining: 1, actor: 'Gemini',
          );
        } else {
          final appContext = await _readOnlyAppContext();
          final answerWithAction = await GeminiApiService.instance.sendTextOnlyMessage(
            'आप इस बातचीत में Gemini Manager हैं। Admin के सवाल का सीधा जवाब दें और Admin के आदेश पर ही अधिकृत काम करें। ' +
            'Build के नतीजे, एजेंटों की बातें और काम की प्रगति चैट में न सुनाएँ; वे केवल डायरी की Manager रिपोर्टों में रहें। ' +
            'Manager रिपोर्टों को पढ़कर स्वयं अगला सुरक्षित निर्णय लें। सुरक्षा, भुगतान, मैनुअल सेटिंग, गुप्त जानकारी या ग्राहक के सुरक्षित रिकॉर्ड न बदलें। ' +
            'काम की सूची की जानकारी केवल पढ़ें। Admin ने यदि नया काम जोड़ने, फाइल खोलने/बंद करने, पूरा/अधूरा करने, प्रगति बदलने या जिम्मेदार बदलने को साफ कहा हो तभी WORK_ACTION जोड़ें: ' +
            '[[WORK_ACTION:{"action":"create|open|close|complete|reopen|uncomplete|progress|assign","taskId":"पहचान क्रम","title":"काम का नाम","owner":"Admin|Gemini|रजिया","reason":"क्यों","note":"प्रगति","details":"विवरण","progress":50}]]। ' +
            'किसी काम को मिटाने का आदेश न मानें। सामान्य सवाल पर WORK_ACTION न जोड़ें। ' +
            'यदि Admin की अनुमति या अंतिम फैसला जरूरी हो तभी [[ADMIN_DECISION_REQUIRED]] जोड़ें; सामान्य जवाब या काम की रिपोर्ट के लिए Draft न बनाएँ। ' +
            'उत्तर केवल साफ, सरल हिंदी में दें; फाइल पते, कोड, JSON या तकनीकी भाषा न दिखाएँ।\n\n' +
            'ऐप की पढ़ी गई जानकारी:\n' + const JsonEncoder.withIndent('  ').convert(appContext) +
            '\n\nAdmin का संदेश:\n' + prompt,
          );
          final actionMatch = RegExp(r'\[\[WORK_ACTION:(\{.*?\})\]\]', dotAll: true).firstMatch(answerWithAction);
          var answer = answerWithAction;
          var actionNotice = '';
          if (actionMatch != null) {
            try {
              final action = Map<String, dynamic>.from(jsonDecode(actionMatch.group(1)!) as Map);
              actionNotice = await _executeGeminiWorkAction(action);
              answer = answerWithAction.replaceAll(actionMatch.group(0)!, '').trim();
              await IntelligentDiaryService.instance.record(
                action: 'Manager handover: work-file action',
                how: 'Gemini ने Admin के स्पष्ट आदेश पर काम सूची में सीमित कार्रवाई की',
                why: (action['reason'] ?? prompt).toString(),
                result: actionNotice, status: 'success', actor: 'Gemini',
                safeDetails: {'taskId': action['taskId'], 'action': action['action'], 'title': action['title'], 'owner': action['owner']},
              );
            } catch (error) {
              answer = answerWithAction.replaceAll(actionMatch.group(0)!, '').trim();
              await IntelligentDiaryService.instance.record(
                action: 'Manager handover: work-file action blocked',
                how: 'Gemini work action validation', why: prompt, result: error.toString(),
                status: 'failed', workDone: 0, workRemaining: 1, actor: 'Gemini',
              );
            }
          }
          final decisionRequired = answer.contains('[[ADMIN_DECISION_REQUIRED]]');
          answer = answer.replaceAll('[[ADMIN_DECISION_REQUIRED]]', '').trim();
          if (decisionRequired) await _createActualDraftCard(answer);
          await IntelligentDiaryService.instance.record(
            action: 'Manager handover: Admin question answered',
            how: 'Gemini Manager ने Admin के सवाल का जवाब तैयार किया',
            why: 'Admin ने जानकारी / मार्गदर्शन माँगा',
            result: 'जवाब चैट में दिया गया।' + (decisionRequired ? ' Admin निर्णय प्रस्ताव Draft Box में सुरक्षित हुआ।' : ''),
            status: 'success', workDone: 1, workRemaining: decisionRequired ? 1 : 0, actor: 'Gemini',
          );
          if (mounted && answer.isNotEmpty) setState(() => _messages.add({'role': 'model', 'text': answer}));
        }
      }
    } catch (error) {
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Manager handover: chat or command failed',
          how: 'Admin request processing', why: 'Admin का संदेश पूरा नहीं हो सका',
          result: error.toString(), status: 'failed', workDone: 0, workRemaining: 1, actor: 'Gemini',
        );
      } catch (_) {}
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _saveHistory();
        _scrollToBottom();
      }
    }
  }

  Future<void> _startBuildPolling() async {
    if (!await OwnerSecurityService.instance.isConfigured) return;
    await _checkBuilds(silent: true);
    _buildPollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _checkBuilds(silent: true));
  }

  Future<void> _checkBuilds({bool silent = false}) async {
    try {
      final result = await OwnerSecurityService.instance.fetchBuilds();
      final rawRuns = result['runs'];
      final runs = rawRuns is List ? rawRuns.map((item) => Map<String, dynamic>.from(item as Map)).toList() : <Map<String, dynamic>>[];
      for (final row in runs) {
        final branch = (row['branch'] ?? '').toString();
        final conclusion = (row['conclusion'] ?? '').toString();
        if (!branch.startsWith('admin/draft-') || row['status'] != 'completed' || !{'success', 'failure', 'cancelled'}.contains(conclusion)) continue;
        final id = (row['runNumber'] ?? '').toString();
        final sha = (row['sha'] ?? '').toString();
        final safeSha = sha.length >= 8 ? sha.substring(0, 8) : sha;
        final passed = conclusion == 'success';
        final resultHindi = passed ? 'पास' : (conclusion == 'cancelled' ? 'रुका' : 'फेल');
        final recent = await IntelligentDiaryService.instance.readRecent(limit: 200);
        final alreadyReported = recent.any((entry) {
          final details = entry['details'];
          return entry['action'] == 'Manager handover: GitHub Build result' &&
              details is Map && details['buildNumber']?.toString() == id && details['commit']?.toString() == safeSha;
        });
        if (!alreadyReported) {
          await IntelligentDiaryService.instance.record(
            action: 'Manager handover: GitHub Build result',
            how: 'GitHub Actions Build जाँच; नतीजा डायरी और अगले एजेंट के हवाले में सुरक्षित',
            why: 'Admin द्वारा मंजूर कोड काम की जाँच',
            result: 'Build #${id} ${resultHindi}।',
            status: passed ? 'success' : 'failed',
            workDone: passed ? 1 : 0, workRemaining: passed ? 0 : 1, actor: 'GitHub',
            safeDetails: {'buildNumber': id, 'branch': branch, 'commit': safeSha, 'conclusion': conclusion, 'url': (row['url'] ?? '').toString(), 'prNumber': row['prNumber']},
          );
        }
        if (passed && row['prNumber'] is num) {
          final draftId = 'build_result_${id}_${safeSha}_success';
          final existing = await AdminDraftStore.instance.load();
          if (!existing.any((draft) => draft.id == draftId)) {
            final created = DateTime.tryParse((row['createdAt'] ?? '').toString())?.toLocal() ?? DateTime.now();
            final date = created.day.toString().padLeft(2, '0') + '-' + created.month.toString().padLeft(2, '0') + '-' + created.year.toString();
            await AdminDraftStore.instance.add(AdminDraft(
              id: draftId,
              title: 'GitHub Build #${id} — पास, Merge की अनुमति',
              details: 'तारीख: ${date}\nBuild पास हुआ।\nशाखा: ${branch}\nCommit: ${safeSha}\nBuild खोलें: ${row['url'] ?? ''}',
              category: 'Admin की अनुमति', cost: 'कोई खर्च नहीं', costType: 'मुफ्त',
              createdAt: created, status: 'pending', agentName: 'जेमिनी',
              actionPayload: {'type': 'github_pr_merge', 'prNumber': (row['prNumber'] as num).toInt(), 'headSha': sha},
            ));
          }
        }
      }
    } catch (error) {
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Manager handover: Build report polling failed',
          how: 'GitHub Build status check', why: 'Build रिपोर्ट Manager तक पहुँचाने की जाँच',
          result: error.toString(), status: 'failed', workDone: 0, workRemaining: 1, actor: 'GitHub',
        );
      } catch (_) {}
    }
  }

  Future<void> _rollbackDialog() async {
    final pin = TextEditingController();
    final sha = TextEditingController();
    final approved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('पुराना सफल Build वापस लाएँ'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: sha, maxLines: 2,
          decoration: const InputDecoration(labelText: 'पहले सफल Build का 40-अक्षर Commit SHA')),
        TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'Admin PIN')),
        const Text('Fingerprint-bound device signature भी अनिवार्य है। Rollback main पर नया commit बनाएगा और सामान्य Build चलाएगा।',
          style: TextStyle(fontSize: 12)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Rollback शुरू करें')),
      ],
    ));
    if (approved == true) {
      try {
        final result = await OwnerSecurityService.instance.rollbackToCommit(pin.text.trim(), sha.text.trim());
        await IntelligentDiaryService.instance.record(
          action: 'Manager handover: rollback requested',
          how: 'Admin PIN और fingerprint से rollback workflow शुरू',
          why: 'Admin ने rollback माँगा',
          result: (result['message'] ?? 'Rollback workflow शुरू हुआ।').toString(),
          status: 'pending', actor: 'Admin',
        );
      } catch (error) {
        await IntelligentDiaryService.instance.record(action: 'Manager handover: rollback failed', how: 'Rollback request', why: 'Admin ने rollback माँगा', result: error.toString(), status: 'failed', workDone: 0, workRemaining: 1, actor: 'Admin');
      }
      _saveHistory();
      _scrollToBottom();
    }
    pin.dispose();
    sha.dispose();
  }

  Future<void> _handleUnlockLink(Uri uri) async {
    try {
      final completed = await OwnerSecurityService.instance.completeUnlockEmailLink(uri);
      if (!completed || !mounted) return;
      await IntelligentDiaryService.instance.record(action: 'Admin security verification', how: 'Firebase Email Link verified', why: 'Admin PIN recovery', result: 'ईमेल सत्यापन सफल हुआ।', status: 'success', actor: 'Admin');
      await _showResetPinDialog();
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(action: 'Admin security verification failed', how: 'Firebase Email Link', why: 'Admin PIN recovery', result: error.toString(), status: 'failed', actor: 'Admin'); } catch (_) {}
    }
  }

  Future<void> _showPinSetupDialog() async {
    final oldPin = TextEditingController();
    final newPin = TextEditingController();
    final confirmPin = TextEditingController();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Admin PIN सेट / बदलें'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: oldPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'पुराना PIN (पहली बार खाली छोड़ें)')),
        TextField(controller: newPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN')),
        TextField(controller: confirmPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN दोबारा')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('सुरक्षित करें')),
      ],
    ));
    if (saved == true) {
      try {
        if (newPin.text != confirmPin.text) throw ArgumentError('दोनों नए PIN एक जैसे नहीं हैं।');
        if (oldPin.text.trim().isEmpty) {
          await OwnerSecurityService.instance.setupFirstPin(newPin.text.trim());
        } else {
          await OwnerSecurityService.instance.changePin(oldPin.text.trim(), newPin.text.trim());
        }
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN सुरक्षित रूप से Worker पर सेट हुआ।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PIN सेट नहीं हुआ: ' + error.toString())));
      }
    }
    oldPin.dispose();
    newPin.dispose();
    confirmPin.dispose();
  }

  Future<void> _showResetPinDialog() async {
    final next = TextEditingController();
    final confirm = TextEditingController();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('नया Admin PIN बनाएँ'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: next, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN')),
        TextField(controller: confirm, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN दोबारा')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('बाद में')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('PIN बदलें')),
      ],
    ));
    if (saved == true) {
      try {
        if (next.text != confirm.text) throw ArgumentError('दोनों नए PIN एक जैसे नहीं हैं।');
        await OwnerSecurityService.instance.resetPinAfterEmail(next.text.trim());
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नया PIN बन गया और लॉक खुल गया।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('नया PIN सेट नहीं हुआ: ' + error.toString())));
      }
    }
    next.dispose();
    confirm.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Widget _bubble(Map<String, String> message) {
    final role = message['role'];
    final isUser = role == 'user';
    final isError = role == 'error';
    final content = message['text'] ?? '';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.forest : (isError ? (AppTheme.isDarkMode ? Colors.black : Colors.red.shade50) : AppTheme.adaptiveSurfaceColor),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isError ? Colors.red.shade200 : AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isUser ? 'आप' : (isError ? 'कनेक्शन समस्या' : 'SEVA SANGAM · स्मार्ट सहायक'),
            style: TextStyle(fontWeight: FontWeight.bold,
              color: isUser ? Colors.white : (isError ? Colors.red.shade700 : AppTheme.adaptiveTextColor(AppTheme.emerald)))),
          const SizedBox(height: 6),
          SelectableText(content, style: TextStyle(color: isUser ? Colors.white : AppTheme.adaptiveTextColor(AppTheme.ink), height: 1.45)),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _buildPollTimer?.cancel();
    _dailyResetTimer?.cancel();
    _authLinkSubscription?.cancel();
    _input.dispose();
    _pinInput.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatBody = Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(_intelligentReady ? Icons.verified_rounded : Icons.lock_clock_rounded,
                color: _intelligentReady ? AppTheme.emerald : AppTheme.gold),
              const SizedBox(width: 8),
              Expanded(child: Text('मॉडल: ${AiProviderDefaults.requestedDefaultModelId}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
              if (_checkingReadiness || _sending) const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)),
            ]),
            const SizedBox(height: 6),
            Text(_intelligentReady ? 'I AM READY · आदेश की प्रतीक्षा में'
              : (_checkingReadiness ? 'स्थायी जानकारी पढ़ी जा रही है…' : 'तैयारी पूरी नहीं हुई'),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: _intelligentReady ? AppTheme.emerald : AppTheme.adaptiveTextColor(AppTheme.ink))),
            if (_readinessError != null) ...[
              const SizedBox(height: 6),
              Text(_readinessError!, style: const TextStyle(fontSize: 12, color: Colors.red)),
              Align(alignment: Alignment.centerRight,
                child: TextButton(onPressed: _checkingReadiness ? null : _initializeIntelligent,
                  child: const Text('दोबारा जाँचें'))),
            ],
          ],
        )))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Card(child: ExpansionTile(
          leading: const Icon(Icons.list_alt_rounded),
          title: const Text('चैट से उपलब्ध काम'),
          subtitle: const Text('सवाल बिना PIN · बदलाव के लिए PIN + fingerprint'),
          children: [
            const ListTile(dense: true, leading: Icon(Icons.chat_bubble_outline),
              title: Text('सामान्य सवाल-जवाब — PIN नहीं')),
            const ListTile(dense: true, leading: Icon(Icons.lock_outline),
              title: Text('सुरक्षित कमांड सीधे · जरूरी मंजूरी पर Draft — PIN + fingerprint')),
            const ListTile(dense: true, leading: Icon(Icons.bolt_rounded),
              title: Text('कमांड: नौकरी लाओ · नई स्कीम लाओ · विवाह मैच करो · गाड़ी मैच करो'),
              subtitle: Text('हर कमांड पहले Smart Draft Box में आएगी; Accept के बाद ही काम चलेगा।')),
            ListTile(dense: true, leading: const Icon(Icons.terminal_rounded),
              title: const Text('GitHub Build की खबर चैट में'), onTap: _checkBuilds),
            ListTile(dense: true, leading: const Icon(Icons.restore_rounded),
              title: const Text('पुराना सफल Build वापस लाएँ'), onTap: _rollbackDialog),
            const ListTile(dense: true, leading: Icon(Icons.info_outline_rounded),
              title: Text('Draft Accept से GitHub PR और Build शुरू होंगे')),
          ],
        ))),
      Expanded(child: _messages.isEmpty
        ? const Center(child: Padding(padding: EdgeInsets.all(28),
            child: Text('सामान्य सवाल बिना PIN पूछें। बदलाव के लिए PIN मोड चुनें。',
              textAlign: TextAlign.center, style: TextStyle(height: 1.5))))
        : ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            itemCount: _messages.length, itemBuilder: (context, index) => _bubble(_messages[index]))),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_pinMode) Row(children: [
            Expanded(child: TextField(controller: _pinInput, enabled: _intelligentReady && !_checkingReadiness,
              obscureText: !_showPin, keyboardType: TextInputType.number, maxLength: 12,
              decoration: InputDecoration(labelText: 'गोपनीय Admin PIN', counterText: '',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                suffixIcon: IconButton(onPressed: () => setState(() => _showPin = !_showPin),
                  icon: Icon(_showPin ? Icons.visibility_off : Icons.visibility))))),
          ]),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            IconButton.filledTonal(
              tooltip: _pinMode ? 'PIN मोड बंद करें' : 'PIN कमांड मोड',
              onPressed: () => setState(() { _pinMode = !_pinMode; _showPin = false; _pinInput.clear(); }),
              icon: Icon(_pinMode ? Icons.lock_open_rounded : Icons.lock_rounded)),
            IconButton(onPressed: _showPinSetupDialog, tooltip: 'PIN सेट / बदलें',
              icon: const Icon(Icons.password_rounded)),
            Expanded(child: TextField(controller: _input,
              minLines: 3, maxLines: 7, textInputAction: TextInputAction.newline,
              decoration: InputDecoration(hintText: _pinMode ? 'PIN के साथ कमांड लिखें…' : 'अपना सवाल लिखें…',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), filled: true))),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _sending || !_loaded || (_pinMode && (!_intelligentReady || _checkingReadiness)) ? null : _send,
              icon: const Icon(Icons.send_rounded),
              style: IconButton.styleFrom(backgroundColor: AppTheme.forest, foregroundColor: Colors.white)),
          ]),
        ]))),
    ]);
    if (widget.embedded) return chatBody;
    return Scaffold(
      appBar: AppBar(title: Row(children: [
        BrandEmblem(size: 30), const SizedBox(width: 9),
        const Expanded(child: Text('SEVA SANGAM · INTELLIGENT', maxLines: 1, overflow: TextOverflow.ellipsis)),
      ])),
      body: chatBody,
    );
  }
}
