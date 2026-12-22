/// Calendar-month reward eligibility in India (IST, UTC+05:30).
/// Call only with the authoritative completion time of a paid, completed order.
/// A qualifying order belongs to exactly one month, even across year boundaries.
class RewardMonthRules {
  static const int specialOfferOrders = 26;
  static const int honorPassOrders = 30;
  static const Duration cashbackDelay = Duration(hours: 24);

  static DateTime inIndia(DateTime time) =>
      time.toUtc().add(const Duration(hours: 5, minutes: 30));

  static String monthKey(DateTime time) {
    final date = inIndia(time);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  static int countForMonth(Iterable<DateTime> completedAt, DateTime now) {
    final month = monthKey(now);
    return completedAt.where((time) =>
        !time.isAfter(now) && monthKey(time) == month).length;
  }

  static int remaining(int count, int target) =>
      count >= target ? 0 : target - count;

  static DateTime cashbackDue(DateTime completedAt) =>
      completedAt.toUtc().add(cashbackDelay);
}
