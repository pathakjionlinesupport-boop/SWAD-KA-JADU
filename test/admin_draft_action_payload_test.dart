import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/services/admin_draft_store.dart';

void main() {
  test('AdminDraft preserves an allow-listed action payload across storage JSON', () {
    final draft = AdminDraft(
      id: 'draft-1',
      title: 'कीमत बदलें',
      details: 'मौजूदा उत्पाद की कीमत बदलें।',
      category: 'AI प्रस्ताव',
      cost: '0',
      costType: 'मुफ्त',
      createdAt: DateTime.utc(2026, 12, 27),
      actionPayload: const {
        'type': 'update_product',
        'productId': 'SKJ-PRD-0001',
        'price': 125,
        'available': true,
        'discountPercent': 10,
      },
    );
    final restored = AdminDraft.fromJson(draft.toJson());
    expect(restored.actionPayload, draft.actionPayload);
    expect(restored.copyWith(status: 'applied').actionPayload, draft.actionPayload);
  });
}
