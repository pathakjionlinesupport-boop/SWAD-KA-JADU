import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('service proposal Reject deletes the document and is Admin-only in rules', () {
    final screen = File('lib/screens/admin_service_matching_screen.dart').readAsStringSync();
    final start = screen.indexOf("if (decision == 'rejected')");
    expect(start, greaterThanOrEqualTo(0));
    final end = screen.indexOf('} else {', start);
    expect(end, greaterThan(start));
    final rejectBranch = screen.substring(start, end);

    expect(rejectBranch, contains('await proposal.reference.delete()'));
    expect(rejectBranch, isNot(contains('proposal.reference.update')));
    expect(rejectBranch, isNot(contains('proposalStatus')));

    final rules = File('firestore.rules').readAsStringSync();
    final ruleStart = rules.indexOf('match /serviceMatchProposals/{proposalId}');
    expect(ruleStart, greaterThanOrEqualTo(0));
    final ruleEnd = rules.indexOf('\n    }', ruleStart);
    expect(ruleEnd, greaterThan(ruleStart));
    final proposalRule = rules.substring(ruleStart, ruleEnd);
    expect(proposalRule, contains('allow delete: if isApprovedAdmin();'));
  });
}
