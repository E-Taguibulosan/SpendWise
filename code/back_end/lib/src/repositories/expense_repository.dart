import '../database/spendwise_database.dart';
import '../errors/backend_exception.dart';
import '../models/expense_filter.dart';
import '../models/expense_record.dart';
import '../models/spending_summary.dart';

/// Provides validated CRUD, search, and reporting operations for expenses.
class ExpenseRepository {
  const ExpenseRepository(this._database, {this.userId = 0});

  final SpendWiseDatabase _database;
  final int userId;

  /// Saves an expense and returns its generated database ID.
  Future<int> create(ExpenseRecord expense) async {
    _validateExpense(expense);
    final values = expense.toDatabaseMap()
      ..remove('id')
      ..['user_id'] = userId;
    return (await _database.database).insert('expenses', values);
  }

  /// Updates an existing expense, failing explicitly if its ID is unknown.
  Future<void> update(ExpenseRecord expense) async {
    _validateExpense(expense);
    final id = expense.id;
    if (id == null || id <= 0) {
      throw const ValidationException(
        'An expense ID is required to update it.',
      );
    }

    final values = expense.toDatabaseMap()..remove('id');
    final changed = await (await _database.database).update(
      'expenses',
      values,
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    if (changed == 0) {
      throw RecordNotFoundException('Expense $id was not found.');
    }
  }

  /// Returns one expense by ID, or null when it does not exist.
  Future<ExpenseRecord?> getById(int id) async {
    final rows = await (await _database.database).query(
      'expenses',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    return rows.isEmpty ? null : ExpenseRecord.fromDatabaseMap(rows.first);
  }

  /// Deletes an expense and reports missing IDs instead of silently succeeding.
  Future<void> delete(int id) async {
    if (id <= 0) {
      throw const ValidationException('Expense ID must be positive.');
    }

    final changed = await (await _database.database).delete(
      'expenses',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    if (changed == 0) {
      throw RecordNotFoundException('Expense $id was not found.');
    }
  }

  /// Removes every expense (monthly budgets are kept) and returns the count.
  Future<int> deleteAll() async {
    return (await _database.database).delete(
      'expenses',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  /// Returns newest expenses first, with optional search, filters, and paging.
  Future<List<ExpenseRecord>> getAll({
    ExpenseFilter filter = const ExpenseFilter(),
  }) async {
    if (filter.limit != null && filter.limit! <= 0) {
      throw const ValidationException('Page limit must be positive.');
    }
    if (filter.offset < 0) {
      throw const ValidationException('Page offset cannot be negative.');
    }
    if (filter.dateFrom != null &&
        filter.dateBefore != null &&
        !filter.dateFrom!.isBefore(filter.dateBefore!)) {
      throw const ValidationException(
        'The start of the date range must be before its end.',
      );
    }

    final clauses = <String>['user_id = ?'];
    final arguments = <Object>[userId];
    final query = filter.search?.trim();
    if (query != null && query.isNotEmpty) {
      clauses.add("description LIKE ? ESCAPE '\\'");
      arguments.add('%${_escapeLike(query)}%');
    }
    final category = filter.category?.trim();
    if (category != null && category.isNotEmpty) {
      clauses.add('category = ?');
      arguments.add(category);
    }
    if (filter.dateFrom != null) {
      clauses.add('date_ms >= ?');
      arguments.add(filter.dateFrom!.millisecondsSinceEpoch);
    }
    if (filter.dateBefore != null) {
      clauses.add('date_ms < ?');
      arguments.add(filter.dateBefore!.millisecondsSinceEpoch);
    }

    final limitClause = filter.limit != null
        ? ' LIMIT ? OFFSET ?'
        : filter.offset > 0
        ? ' LIMIT -1 OFFSET ?'
        : '';
    if (filter.limit != null) {
      arguments
        ..add(filter.limit!)
        ..add(filter.offset);
    } else if (filter.offset > 0) {
      arguments.add(filter.offset);
    }

    final whereClause = clauses.isEmpty
        ? ''
        : ' WHERE ${clauses.join(' AND ')}';
    final rows = await (await _database.database).rawQuery(
      'SELECT * FROM expenses$whereClause '
      'ORDER BY date_ms DESC, id DESC$limitClause',
      arguments,
    );
    return rows.map(ExpenseRecord.fromDatabaseMap).toList(growable: false);
  }

  /// Calculates total and per-category spending for a calendar period.
  Future<SpendingSummary> getSummary({
    required SummaryPeriod period,
    DateTime? referenceDate,
  }) async {
    final range = _periodRange(period, referenceDate ?? DateTime.now());
    final db = await _database.database;
    final totals = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_cents), 0) AS total_cents, '
      'COUNT(*) AS expense_count FROM expenses '
      'WHERE user_id = ? AND date_ms >= ? AND date_ms < ?',
      [
        userId,
        range.start.millisecondsSinceEpoch,
        range.endExclusive.millisecondsSinceEpoch,
      ],
    );
    final categories = await db.rawQuery(
      'SELECT category, SUM(amount_cents) AS total_cents FROM expenses '
      'WHERE user_id = ? AND date_ms >= ? AND date_ms < ? '
      'GROUP BY category ORDER BY total_cents DESC',
      [
        userId,
        range.start.millisecondsSinceEpoch,
        range.endExclusive.millisecondsSinceEpoch,
      ],
    );

    return SpendingSummary(
      period: period,
      start: range.start,
      endExclusive: range.endExclusive,
      totalAmount: (totals.first['total_cents'] as int) / 100,
      expenseCount: totals.first['expense_count'] as int,
      amountByCategory: {
        for (final row in categories)
          row['category'] as String: (row['total_cents'] as int) / 100,
      },
    );
  }

  void _validateExpense(ExpenseRecord expense) {
    if (expense.description.trim().isEmpty) {
      throw const ValidationException('Expense description is required.');
    }
    if (expense.amount.isNaN ||
        expense.amount.isInfinite ||
        expense.amount <= 0) {
      throw const ValidationException(
        'Expense amount must be a positive number.',
      );
    }
    final cents = expense.amount * 100;
    if ((cents - cents.round()).abs() > 0.000001) {
      throw const ValidationException(
        'Expense amount cannot have more than two decimal places.',
      );
    }
    if (expense.category.trim().isEmpty) {
      throw const ValidationException('Expense category is required.');
    }
    if (expense.paymentMethod.trim().isEmpty) {
      throw const ValidationException('Payment method is required.');
    }
    if (expense.date.isAfter(DateTime.now())) {
      throw const ValidationException('Expense date cannot be in the future.');
    }
  }

  String _escapeLike(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  ({DateTime start, DateTime endExclusive}) _periodRange(
    SummaryPeriod period,
    DateTime referenceDate,
  ) {
    final startOfDay = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    switch (period) {
      case SummaryPeriod.today:
        return (
          start: startOfDay,
          endExclusive: startOfDay.add(const Duration(days: 1)),
        );
      case SummaryPeriod.thisWeek:
        final monday = startOfDay.subtract(
          Duration(days: startOfDay.weekday - DateTime.monday),
        );
        return (
          start: monday,
          endExclusive: monday.add(const Duration(days: 7)),
        );
      case SummaryPeriod.thisMonth:
        final monthStart = DateTime(referenceDate.year, referenceDate.month);
        return (
          start: monthStart,
          endExclusive: DateTime(referenceDate.year, referenceDate.month + 1),
        );
    }
  }
}
