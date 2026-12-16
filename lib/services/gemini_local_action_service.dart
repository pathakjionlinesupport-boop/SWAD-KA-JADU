import '../services/admin_draft_store.dart';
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
