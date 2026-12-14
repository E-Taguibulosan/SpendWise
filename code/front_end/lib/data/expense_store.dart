import 'dart:collection';

import 'package:spendwise_backend/spendwise_backend.dart';

import '../models/expense.dart';

/// The one place the screens go to read and change saved data.
///
/// It connects the UI to the SQLite backend (`code/back_end`):
///  - Reads are SYNCHRONOUS from an in-memory copy, so the screens can keep
///    calling [expenses] inside build().
///  - Writes are ASYNC: they save to SQLite first, then refresh the copy, so
///    the screen always shows what is really stored.
///
/// Backend errors ([ValidationException], [RecordNotFoundException]) are not
/// caught here. The screens catch [BackendException] and show its message.
class ExpenseStore {
  ExpenseStore(SpendWiseDatabase database, {int userId = 0})
      : _database = database,
        _expenseRepository = ExpenseRepository(database, userId: userId),
        _budgetRepository = BudgetRepository(database, userId: userId),
        _userId = userId;

  /// The store the app uses (real database on the phone).
  static final ExpenseStore instance = ExpenseStore(SpendWiseDatabase());

  final SpendWiseDatabase _database;
  ExpenseRepository _expenseRepository;
  BudgetRepository _budgetRepository;
  int _userId;
  int get userId => _userId;

  Future<void> switchUser(int userId) async {
    _userId = userId;
    _expenseRepository = ExpenseRepository(_database, userId: userId);
    _budgetRepository = BudgetRepository(_database, userId: userId);
    await load();
  }

  List<Expense> _expenses = const [];
  double? _budget;
  String? _budgetMonth; // "YYYY-MM" the cached budget belongs to

  /// All expenses, newest first. Read-only.
  List<Expense> get expenses => UnmodifiableListView(_expenses);

  /// This month's budget, or null if the user has not set one yet.
  /// Returns null again when a new month starts, so the user is asked to
  /// set a budget for it (budgets are saved per month).
  double? get monthlyBudget =>
      _budgetMonth == _monthKey(DateTime.now()) ? _budget : null;

  /// Loads saved expenses and this month's budget from SQLite.
  /// Call once before the first screen is shown.
  Future<void> load() async {
    await _reloadExpenses();
    _budget = await _budgetRepository.getMonthlyBudget();
    _budgetMonth = _monthKey(DateTime.now());
  }

  Future<void> add(Expense expense) async {
    await _expenseRepository.create(_toRecord(expense));
    await _reloadExpenses();
  }

  Future<void> update(Expense expense) async {
    await _expenseRepository.update(_toRecord(expense));
    await _reloadExpenses();
  }

  Future<void> delete(int id) async {
    await _expenseRepository.delete(id);
    await _reloadExpenses();
  }

  /// Deletes every expense. The monthly budget is kept.
  Future<void> deleteAll() async {
    await _expenseRepository.deleteAll();
    await _reloadExpenses();
  }

  Future<void> setMonthlyBudget(double amount) async {
    await _budgetRepository.setMonthlyBudget(amount);
    _budget = amount;
    _budgetMonth = _monthKey(DateTime.now());
  }

  Future<void> _reloadExpenses() async {
    final records = await _expenseRepository.getAll();
    _expenses = records.map(_fromRecord).toList(growable: false);
  }

  String _monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  ExpenseRecord _toRecord(Expense e) => ExpenseRecord(
        id: e.id,
        description: e.description,
        amount: e.amount,
        category: e.category,
        paymentMethod: e.paymentMethod,
        date: e.date,
      );

  Expense _fromRecord(ExpenseRecord r) => Expense(
        id: r.id,
        description: r.description,
        amount: r.amount,
        category: r.category,
        paymentMethod: r.paymentMethod,
        date: r.date,
      );
}
