import '../services/admin_draft_store.dart';
import 'gemini_action_audit_store.dart';
import '../services/category_visibility_store.dart';
import '../services/menu_item_store.dart';
import 'poster_draft_service.dart';

/// Local, allow-listed actions that Gemini may call from the admin app.
/// No credentials, payment operations, destructive actions, or code writes live here.
class GeminiLocalActionService {
  GeminiLocalActionService._();

  static final GeminiLocalActionService instance = GeminiLocalActionService._();

  static const List<Map<String, dynamic>> declarations = [
    {
      'name': 'get_menu_items',
      'description': 'Read the current menu items stored on this device. This is read-only.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {},
      },
    },
    {
      'name': 'get_category_visibility',
      'description': 'Read which fixed menu categories are currently visible. This is read-only.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {},
      },
    },
    {
      'name': 'update_menu_item_content',
      'description': 'Update only an existing menu item name or description. Price, category, availability and deletion are not allowed by this action.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'itemId': {'type': 'STRING', 'description': 'Exact existing menu item ID from get_menu_items'},
          'name': {'type': 'STRING', 'description': 'New item name, optional'},
          'description': {'type': 'STRING', 'description': 'New description, optional'},
        },
        'required': ['itemId'],
      },
    },
    {
      'name': 'set_category_visibility',
      'description': 'Show or hide one known menu category. At least one category must remain visible.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'categoryId': {'type': 'STRING', 'enum': ['breakfast', 'indian', 'fast_food', 'chinese', 'south_indian', 'snacks']},
          'visible': {'type': 'BOOLEAN'},
        },
        'required': ['categoryId', 'visible'],
      },
    },
    {
      'name': 'create_daily_master_sheet',
      'description': 'Create and save a factual daily operations report in Admin Draft Box using only local menu, category, draft and Gemini action-log records. Sales, stock, payment and customer feedback data must be marked unavailable because no connected source exists. This is on-demand only; it does not schedule a 10 PM task.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {},
      },
    },
    {
      'name': 'create_poster_draft',
      'description': 'Create a polished 4:5 Haridwar-themed illustrated poster image and save it with its Hindi copy in Admin Draft Box. This is graphic poster artwork, not photorealistic AI photo generation.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'title': {'type': 'STRING', 'description': 'Short poster title'},
          'headline': {'type': 'STRING', 'description': 'Main Hindi headline'},
          'message': {'type': 'STRING', 'description': 'Supporting Hindi message'},
          'theme': {'type': 'STRING', 'enum': ['ganga', 'temple', 'food', 'festival']},
        },
        'required': ['title', 'headline', 'message', 'theme'],
      },
    },
    {
      'name': 'create_admin_draft',
      'description': 'Save a proposal in the Admin Draft Box. This does not apply the proposal to live app data.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'title': {'type': 'STRING', 'description': 'Short proposal title'},
          'details': {'type': 'STRING', 'description': 'Reason, evidence, suggested change, benefits and risks'},
          'category': {'type': 'STRING', 'enum': ['ऐप सामग्री', 'डिजाइन', 'फीचर', 'AI सेवा', 'अन्य']},
          'cost': {'type': 'STRING', 'description': 'Estimated cost in rupees, or मूल्यांकन आवश्यक'},
          'costType': {'type': 'STRING', 'enum': ['मुफ्त', 'एक बार भुगतान', 'मासिक भुगतान', 'मूल्यांकन आवश्यक']},
        },
        'required': ['title', 'details'],
      },
    },
  ];

  Future<Map<String, dynamic>> execute(
    String name,
    Map<String, dynamic> args,
  ) async {
    final startedAt = DateTime.now();
    try {
      final result = await _execute(name, args);
      await GeminiActionAuditStore.instance.record(
        action: name,
        arguments: args,
        result: result,
        success: result['ok'] == true,
        startedAt: startedAt,
      );
      return result;
    } catch (error) {
      await GeminiActionAuditStore.instance.record(
        action: name,
        arguments: args,
        result: {'error': error.toString()},
        success: false,
        startedAt: startedAt,
      );
      rethrow;
    }
  }


  /// Creates the daily report from local records only. Scheduled reports are
  /// de-duplicated by local calendar date so WorkManager retries cannot create
  /// multiple copies of the same day's report.
  Future<Map<String, dynamic>> createDailyMasterSheet({bool scheduled = false}) async {
    await MenuItemStore.instance.load();
    await CategoryVisibilityStore.instance.load();
    final menuItems = MenuItemStore.instance.items.value;
    final visibleCategories = CategoryVisibilityStore.instance.visible.value;
    final drafts = await AdminDraftStore.instance.load();
    final logs = await GeminiActionAuditStore.instance.load();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateKey = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final dateLabel = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    final reportTitle = 'Daily Master Sheet — $dateLabel';
    final reportId = scheduled ? 'daily_master_$dateKey' : 'daily_master_${now.microsecondsSinceEpoch}';

    if (scheduled && drafts.any((draft) => draft.id == reportId || draft.title == reportTitle)) {
      return {
        'ok': true,
        'saved': false,
        'alreadyExists': true,
        'message': 'आज की दैनिक मास्टर शीट पहले से मौजूद है; दूसरी प्रति नहीं बनाई गई।',
      };
    }

    final todayLogs = logs.where((entry) {
      final timestamp = DateTime.tryParse(entry['timestamp']?.toString() ?? '');
      return timestamp != null && !timestamp.toLocal().isBefore(today);
    }).toList();
    final successfulActions = todayLogs.where((entry) => entry['success'] == true).length;
    final failedActions = todayLogs.length - successfulActions;
    final pendingDrafts = drafts.where((draft) => draft.status == 'pending').length;
    final appliedDrafts = drafts.where((draft) => draft.status == 'applied').length;
    final availableItems = menuItems.where((item) => item.available).length;
    final report = [
      'DAILY MASTER SHEET — $dateLabel',
      '',
      'रिपोर्ट का आधार: इस फोन में उपलब्ध स्थानीय रिकॉर्ड।',
      scheduled ? 'रिपोर्ट प्रकार: रात की स्वचालित रिपोर्ट।' : 'रिपोर्ट प्रकार: मांग पर बनाई गई रिपोर्ट।',
      '',
      '1. ऐप और मेन्यू स्थिति',
      'कुल स्थानीय मेन्यू आइटम: ${menuItems.length}',
      'उपलब्ध चिह्नित आइटम: $availableItems',
      'बंद चिह्नित आइटम: ${menuItems.length - availableItems}',
      'दिखाई देने वाली कैटेगरी: ${visibleCategories.length}/${CategoryVisibilityStore.categoryIds.length}',
      '',
      '2. Draft स्थिति',
      'कुल Draft: ${drafts.length}',
      'लंबित: $pendingDrafts',
      'लागू: $appliedDrafts',
      '',
      '3. Gemini गतिविधि — आज',
      'कुल दर्ज Actions: ${todayLogs.length}',
      'सफल: $successfulActions',
      'असफल: $failedActions',
      '',
      '4. बिक्री और वित्त',
      'बिक्री/आय: डेटा उपलब्ध नहीं — बिक्री रिकॉर्ड/साझा सर्वर कनेक्ट नहीं है।',
      'खर्च/खरीद: डेटा उपलब्ध नहीं।',
      'भुगतान स्थिति: डेटा उपलब्ध नहीं — भुगतान प्रदाता रिकॉर्ड उपलब्ध नहीं है।',
      '',
      '5. स्टॉक और ग्राहक प्रतिक्रिया',
      'वास्तविक स्टॉक/इन्वेंटरी: डेटा उपलब्ध नहीं।',
      'ग्राहक शिकायत/फीडबैक: डेटा उपलब्ध नहीं — ग्राहक फीडबैक स्रोत कनेक्ट नहीं है।',
      '',
      '6. सीमाएँ और अगला कदम',
      'यह रिपोर्ट केवल इस डिवाइस के स्थानीय डेटा पर आधारित है; इसे सभी ग्राहकों या व्यवसाय के वास्तविक बिक्री/स्टॉक का रिकॉर्ड न मानें।',
      'रात 10 बजे का शेड्यूल Android की बैटरी और पृष्ठभूमि सीमाओं के कारण कुछ देर से चल सकता है।',
    ].join('\n');

    await AdminDraftStore.instance.add(AdminDraft(
      id: reportId,
      title: reportTitle,
      details: report,
      category: 'ऐप सामग्री',
      cost: '0',
      costType: 'मुफ्त',
      createdAt: now,
    ));
    return {
      'ok': true,
      'saved': true,
      'draftId': reportId,
      'scope': 'केवल इस डिवाइस का स्थानीय रिकॉर्ड',
      'message': 'दैनिक मास्टर शीट Draft Manager में सेव हो गई। बिक्री, स्टॉक, भुगतान और ग्राहक फीडबैक को अनुपलब्ध चिह्नित किया गया है।',
      'report': report,
    };
  }

  Future<Map<String, dynamic>> _execute(
    String name,
    Map<String, dynamic> args,
  ) async {
    switch (name) {
      case 'get_menu_items':
        await MenuItemStore.instance.load();
        final items = MenuItemStore.instance.items.value;
        return {
          'ok': true,
          'scope': 'इस डिवाइस का स्थानीय डेटा; सर्वर/दूसरे ग्राहकों का डेटा नहीं',
          'count': items.length,
          'items': items.map((item) => item.toJson()).toList(),
        };
      case 'get_category_visibility':
        await CategoryVisibilityStore.instance.load();
        final visible = CategoryVisibilityStore.instance.visible.value;
        return {
          'ok': true,
          'visibleCategoryIds': visible.toList()..sort(),
          'allCategoryIds': CategoryVisibilityStore.categoryIds.toList()..sort(),
        };
      case 'update_menu_item_content':
        await MenuItemStore.instance.load();
        final itemId = (args['itemId'] ?? '').toString().trim();
        final index = MenuItemStore.instance.items.value.indexWhere((item) => item.id == itemId);
        if (itemId.isEmpty || index < 0) {
          return {'ok': false, 'error': 'दिया गया मेन्यू आइटम ID नहीं मिला। पहले get_menu_items चलाएँ।'};
        }
        final current = MenuItemStore.instance.items.value[index];
        final hasName = args.containsKey('name');
        final hasDescription = args.containsKey('description');
        if (!hasName && !hasDescription) {
          return {'ok': false, 'error': 'नाम या विवरण में से कम-से-कम एक बदलाव देना जरूरी है।'};
        }
        final nextName = hasName ? (args['name'] ?? '').toString().trim() : current.name;
        final nextDescription = hasDescription ? (args['description'] ?? '').toString().trim() : current.description;
        if (nextName.isEmpty || nextName.length > 100 || nextDescription.length > 1000) {
          return {'ok': false, 'error': 'नाम खाली/100 अक्षरों से बड़ा या विवरण 1000 अक्षरों से बड़ा नहीं हो सकता।'};
        }
        final updated = current.copyWith(name: nextName, description: nextDescription);
        await MenuItemStore.instance.update(updated);
        return {
          'ok': true,
          'updated': true,
          'scope': 'केवल इस डिवाइस का स्थानीय मेन्यू डेटा',
          'before': {'name': current.name, 'description': current.description},
          'after': {'name': updated.name, 'description': updated.description},
          'note': 'कीमत, कैटेगरी, उपलब्धता और डिलीट नहीं बदले गए।',
        };
      case 'set_category_visibility':
        await CategoryVisibilityStore.instance.load();
        final categoryId = (args['categoryId'] ?? '').toString();
        final rawVisible = args['visible'];
        if (rawVisible is! bool) {
          return {'ok': false, 'error': 'visible का मान true या false होना चाहिए।'};
        }
        final before = CategoryVisibilityStore.instance.visible.value.contains(categoryId);
        final changed = await CategoryVisibilityStore.instance.setVisible(categoryId, rawVisible);
        if (!changed) {
          return {'ok': false, 'error': 'कैटेगरी ID अमान्य है या कम-से-कम एक कैटेगरी दिखती रहनी चाहिए।'};
        }
        return {
          'ok': true,
          'updated': true,
          'categoryId': categoryId,
          'before': before,
          'after': rawVisible,
          'scope': 'केवल इस डिवाइस की स्थानीय कैटेगरी सेटिंग',
        };
      case 'create_daily_master_sheet':
        return createDailyMasterSheet();
      case 'create_poster_draft':
        final title = (args['title'] ?? '').toString().trim();
        final headline = (args['headline'] ?? '').toString().trim();
        final message = (args['message'] ?? '').toString().trim();
        final theme = (args['theme'] ?? 'ganga').toString();
        const themes = {'ganga', 'temple', 'food', 'festival'};
        if (title.isEmpty || headline.isEmpty || message.isEmpty || title.length > 70 || headline.length > 120 || message.length > 240 || !themes.contains(theme)) {
          return {'ok': false, 'error': 'पोस्टर का शीर्षक, संदेश या विषय मान्य नहीं है।'};
        }
        final imagePath = await PosterDraftService.createPoster(title: title, headline: headline, message: message, theme: theme);
        final id = DateTime.now().microsecondsSinceEpoch.toString();
        await AdminDraftStore.instance.add(AdminDraft(
          id: id,
          title: title,
          details: 'मुख्य संदेश: $headline\\n$message\\n\\nचित्र शैली: $theme विषय पर तैयार किया गया चित्रयुक्त पोस्टर। यह स्थानीय चित्र-रचना है, वास्तविक फोटो-जनरेशन नहीं।',
          category: 'डिजाइन',
          cost: '0',
          costType: 'मुफ्त',
          createdAt: DateTime.now(),
          imagePath: imagePath,
        ));
        return {'ok': true, 'saved': true, 'draftId': id, 'imageCreated': true, 'message': 'चित्रयुक्त पोस्टर और हिंदी संदेश प्रस्ताव सूची में सुरक्षित कर दिए गए हैं।'};
      case 'create_admin_draft':
        final title = (args['title'] ?? '').toString().trim();
        final details = (args['details'] ?? '').toString().trim();
        if (title.isEmpty || details.isEmpty) {
          return {'ok': false, 'error': 'प्रस्ताव का नाम और विवरण जरूरी हैं।'};
        }
        if (title.length > 70 || details.length > 5000) {
          return {'ok': false, 'error': 'प्रस्ताव का शीर्षक या विवरण तय सीमा से बड़ा है।'};
        }
        const categories = {'ऐप सामग्री', 'डिजाइन', 'फीचर', 'AI सेवा', 'अन्य'};
        const costTypes = {'मुफ्त', 'एक बार भुगतान', 'मासिक भुगतान', 'मूल्यांकन आवश्यक'};
        final category = (args['category'] ?? 'अन्य').toString();
        final costType = (args['costType'] ?? 'मूल्यांकन आवश्यक').toString();
        final cost = (args['cost'] ?? 'मूल्यांकन आवश्यक').toString();
        if (!categories.contains(category) || !costTypes.contains(costType)) {
          return {'ok': false, 'error': 'विभाग या लागत का प्रकार मान्य नहीं है।'};
        }
        await AdminDraftStore.instance.add(AdminDraft(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
          details: details,
          category: category,
          cost: cost,
          costType: costType,
          createdAt: DateTime.now(),
        ));
        return {
          'ok': true,
          'saved': true,
          'message': 'प्रस्ताव Admin Draft Box में सेव हुआ; कोई live बदलाव लागू नहीं किया गया।',
        };
      default:
        return {'ok': false, 'error': 'यह action उपलब्ध या अनुमत नहीं है।'};
    }
  }
}
