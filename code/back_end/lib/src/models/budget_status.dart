/// Current month's budget and spending progress.
class BudgetStatus {
  const BudgetStatus({
    required this.month,
    required this.budgetAmount,
    required this.spentAmount,
  });

  final DateTime month;
  final double budgetAmount;
  final double spentAmount;

  double get remainingAmount => budgetAmount - spentAmount;

  bool get isExceeded => spentAmount > budgetAmount;

  /// A progress-bar-friendly value capped between zero and one.
  double get progress => (spentAmount / budgetAmount).clamp(0, 1).toDouble();
}
