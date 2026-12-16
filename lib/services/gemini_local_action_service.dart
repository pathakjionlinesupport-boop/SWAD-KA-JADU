import '../services/admin_draft_store.dart';
import 'gemini_action_audit_store.dart';
import '../services/category_visibility_store.dart';
import '../services/menu_item_store.dart';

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
