import 'package:sqflite/sqflite.dart';

import '../database/spendwise_database.dart';
import '../errors/backend_exception.dart';
import '../models/budget_status.dart';
import '../models/spending_summary.dart';
import 'expense_repository.dart';

/// Persists one budget per calendar month and computes its spending status.
class BudgetRepository {
  BudgetRepository(this._database, {this.userId = 0})
      : _expenses = ExpenseRepository(_database, userId: userId);

  final SpendWiseDatabase _database;
  final int userId;
  final ExpenseRepository _expenses;

  /// Creates or replaces the budget for the selected month.
  Future<void> setMonthlyBudget(double amount, {DateTime? month}) async {
    _validateAmount(amount);
    final key = _monthKey(month ?? DateTime.now());
    await (await _database.database).insert('monthly_budgets', {
      'user_id': userId,
      'month_key': key,
      'amount_cents': (amount * 100).round(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns the configured budget amount, or null if no budget exists.
  Future<double?> getMonthlyBudget({DateTime? month}) async {
    final rows = await (await _database.database).query(
      'monthly_budgets',
      columns: ['amount_cents'],
      where: 'user_id = ? AND month_key = ?',
      whereArgs: [userId, _monthKey(month ?? DateTime.now())],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return (rows.first['amount_cents'] as int) / 100;
  }

  /// Computes remaining funds and over-budget status for a selected month.
  Future<BudgetStatus?> getStatus({DateTime? month}) async {
    final selectedMonth = month ?? DateTime.now();
    final budget = await getMonthlyBudget(month: selectedMonth);
    if (budget == null) return null;

    final summary = await _expenses.getSummary(
      period: SummaryPeriod.thisMonth,
      referenceDate: selectedMonth,
    );
    return BudgetStatus(
      month: DateTime(selectedMonth.year, selectedMonth.month),
      budgetAmount: budget,
      spentAmount: summary.totalAmount,
    );
  }

  String _monthKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}';

  void _validateAmount(double amount) {
    if (amount.isNaN || amount.isInfinite || amount <= 0) {
      throw const ValidationException(
        'Monthly budget must be a positive number.',
      );
    }
    final cents = amount * 100;
    if ((cents - cents.round()).abs() > 0.000001) {
      throw const ValidationException(
        'Monthly budget cannot have more than two decimal places.',
      );
    }
  }
}
