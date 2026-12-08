/// Named calendar windows supported by the spending summary query.
enum SummaryPeriod { today, thisWeek, thisMonth }

/// Totals for a period, including category-level breakdowns.
class SpendingSummary {
  const SpendingSummary({
    required this.period,
    required this.start,
    required this.endExclusive,
    required this.totalAmount,
    required this.expenseCount,
    required this.amountByCategory,
  });

  final SummaryPeriod period;
  final DateTime start;
  final DateTime endExclusive;
  final double totalAmount;
  final int expenseCount;
  final Map<String, double> amountByCategory;
}
