import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Work Registry is Firestore-backed and done requires evidence', () {
    final source = File('lib/screens/admin_work_registry_screen.dart').readAsStringSync();
    expect(source, contains("collection('adminWorkRegistry')"));
    expect(source, contains("'done' &&"));
    expect(source, contains("'evidence'"));
    expect(source, contains("'running'=>'चल रहा है'"));
    expect(source, contains("'running'=>'चल रहा है'"));
    expect(source, contains("_=>'बाकी है'"));
    expect(source, contains("'high'=>'बहुत जरूरी'"));
    expect(source, contains("जिम्मेदारी नहीं बदली गई"));
    expect(source, contains('firstBlockedAt'));
    expect(source, isNot(contains('static const _items')));
  });

  test('Registry uses fixed categories and Audit writes Drafts only', () {
    final screen = File('lib/screens/admin_work_registry_screen.dart').readAsStringSync();
    final publisher = File('scripts/publish_admin_work_registry.mjs').readAsStringSync();
    for (final category in [
      'Navigation & Screens',
      'Services & Service Modules',
      'Orders & Payments',
      'Firestore & Data',
      'Security & Access',
      'AI & Governance',
      'Admin Workflow & Draft Box',
      'Localization & Global Settings',
      'Notifications & Updates',
      'Backend & Cloudflare',
      'Android & Release',
      'Testing & Quality',
      'Documentation & Compliance',
      'Retention & Recovery',
      'General & Integration',
    ]) {
      expect(screen, contains(category));
      expect(publisher, contains(category));
    }
    expect(screen, contains('काम का पूरा विवरण'));
    expect(screen, contains('Master Work List • कुल:'));
    expect(screen, contains('ExpansionTile('));
    expect(screen, contains("d['howTo']"));
    expect(screen, contains("d['appPath']"));
    expect(screen, contains("d['detailsHi']"));
    expect(screen, contains("d['detailsEn']"));
    expect(screen, isNot(contains('पहचान:')));
    expect(screen, isNot(contains('स्रोत फाइलें:')));
    expect(screen, contains('Order '));
    expect(screen, contains('Work List'));
    expect(File('firestore.rules').readAsStringSync(), contains("'appPath'"));
    expect(screen, isNot(contains("if(nextRepeat>=2) owner=")));
    expect(publisher, contains("mode:'INCREMENTAL_DRAFT_ONLY'"));
    expect(publisher, contains("db.collection('localAdminDrafts')"));
    expect(publisher, contains('draftRef.create(draft)'));
    expect(publisher, contains('registryFullCollectionReads:0'));
    expect(publisher, contains('auditHistoryReads:0'));
    expect(publisher, contains("db.collection('adminWorkRegistry').doc(taskIdentity)"));
    expect(publisher, contains("db.collection('adminTrash').doc('localAdminDrafts__'+taskIdentity)"));
    expect(publisher, contains('quotaStopped'));
    expect(publisher, contains('break; // One stop. No retries or subsequent candidate reads.'));
    expect(publisher, isNot(contains("db.collection('adminWorkRegistry').get()")));
    expect(publisher, isNot(contains("doc.ref.collection('auditHistory')")));
  });

  test('Audit Drafts use the existing Smart Draft Box and only Accept promotes work', () {
    final store = File('lib/services/admin_draft_store.dart').readAsStringSync();
    final actions = File('lib/services/admin_draft_action_service.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    final manager = File('lib/screens/admin_draft_manager_screen.dart').readAsStringSync();
    expect(store, contains("collection('localAdminDrafts')"));
    expect(store, contains("ref.update({'status': updated.status})"));
    expect(store, contains('byId[doc.id] = AdminDraft.fromJson(data)'));
    expect(actions, contains("case 'add_work_registry_task': return _addWorkRegistryTask(payload);"));
    expect(actions, contains("_db.collection('adminWorkRegistry').doc(taskId)"));
    expect(actions, contains('if (current.exists) return;'));
    expect(actions, contains("'status': 'pending'"));
    expect(manager, contains('_approve(draft)'));
    expect(manager, contains('_reject(draft)'));
    expect(manager, contains('_alternative(draft)'));
    expect(rules, contains('match /localAdminDrafts/{draftId}'));
    expect(rules, contains("request.resource.data.status == 'pending'"));
  });

  test('Customer chat title and tooltips use the bilingual service dictionary', () {
    final screen = File('lib/screens/customer_extra_screens.dart').readAsStringSync();
    final dictionary = File('lib/utils/service_localization.dart').readAsStringSync();
    expect(screen, contains("serviceText(context, 'सेवा संगम स्वाद का जादू कस्टमर चैट')"));
    expect(dictionary, contains("'सेवा संगम स्वाद का जादू कस्टमर चैट': 'Seva Sangam Swad Ka Jadu Customer Chat'"));
  });
  test('Global registry lock uses the same single-entry activeTaskIds map in app and rules', () {
    final screen = File('lib/screens/admin_work_registry_screen.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(screen, contains("active.values.any((value)=>value==doc.id)"));
    expect(screen, contains("..clear()"));
    expect(rules, contains("request.resource.data.activeTaskIds is map"));
    expect(rules, contains("request.resource.data.activeTaskIds.size() <= 1"));
    expect(rules, isNot(contains("request.resource.data.activeTaskId is string")));
  });

  test('Task checkpoints are immutable, Admin-only and resumed from the latest record', () {
    final screen = File('lib/screens/admin_work_registry_screen.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(screen, contains("collection('checkpoints')"));
    expect(screen, contains("Checkpoint से दोबारा शुरू"));
    expect(rules, contains("match /adminWorkRegistry/{taskId}/checkpoints/{checkpointId}"));
    expect(rules, contains("allow update, delete: if false"));
  });

  test('Daily existing Gemini registry workflow runs at 10 AM IST without a duplicate workflow', () {
    final workflow = File('.github/workflows/daily-admin-gemini-registry.yml').readAsStringSync();
    expect(workflow, contains("cron: '30 4 * * *'"));
    expect(workflow, contains('REGISTRY_MODE: draft-only'));
    expect(workflow, isNot(contains("cron: '30 2 * * *'")));
  });
  test('Admin Work Registry displays green, yellow, red and waiting aggregate counts', () {
    final screen = File('lib/screens/admin_work_registry_screen.dart').readAsStringSync();
    expect(screen, contains('Master Work List • कुल:'));
    expect(screen, contains(r'हरे: $green'));
    expect(screen, contains(r'पीले: $yellow'));
    expect(screen, contains(r'लाल: $red'));
    expect(screen, contains(r'प्रतीक्षा: $waiting'));
  });

  test('Build failure Draft action records evidence on the same locked Task', () {
    final actions = File('lib/services/admin_draft_action_service.dart').readAsStringSync();
    final workflow = File('.github/workflows/daily-admin-gemini-registry.yml').readAsStringSync();
    final publisher = File('scripts/publish_build_failure_draft.mjs').readAsStringSync();
    expect(actions, contains("case 'record_build_failure': return _recordBuildFailure(payload);"));
    expect(actions, contains("active.values.any((value) => value == taskId)"));
    expect(actions, contains("'status': 'running'"));
    expect(actions, contains("'agentWaitReason': 'build-failure'"));
    expect(actions, contains("'attempts': attempts"));
    expect(workflow, contains('workflow_run:'));
    expect(workflow, contains("Retrieve the completed Build's actual GitHub Actions log"));
    expect(publisher, contains("type: 'record_build_failure'"));
    expect(publisher, contains("No unique active Master Work List Task"));
  });

}
