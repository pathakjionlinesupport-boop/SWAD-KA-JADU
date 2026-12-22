import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/services/reward_month_rules.dart';

void main() {
  test('counts only the current Indian calendar month', () {
    final now = DateTime.parse('2026-12-31T18:30:00Z');
    final times = [
      DateTime.parse('2026-12-31T18:29:59Z'),
      DateTime.parse('2026-12-31T18:30:00Z'),
      DateTime.parse('2027-01-01T00:00:00Z'),
    ];
    expect(RewardMonthRules.monthKey(now), '2027-01');
    expect(RewardMonthRules.countForMonth(times, now), 1);
    expect(RewardMonthRules.remaining(1, 30), 29);
  });
  test('thresholds do not carry over and remaining never negative', () {
    expect(RewardMonthRules.remaining(25, 26), 1);
    expect(RewardMonthRules.remaining(30, 30), 0);
    expect(RewardMonthRules.remaining(31, 30), 0);
  });
  test('cashback due is 24 hours after completion', () {
    final completed = DateTime.parse('2026-12-31T18:30:00Z');
    expect(RewardMonthRules.cashbackDue(completed), completed.add(const Duration(hours: 24)));
  });
}
