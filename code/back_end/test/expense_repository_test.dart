import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise_backend/spendwise_backend.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SpendWiseDatabase database;
  late ExpenseRepository expenses;
  late BudgetRepository budgets;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    database = SpendWiseDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    expenses = ExpenseRepository(database);
    budgets = BudgetRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('persists expense CRUD with exact cents', () async {
    final id = await expenses.create(_expense(amount: 12.34));
    final saved = await expenses.getById(id);

    expect(saved, isNotNull);
    expect(saved!.amount, 12.34);
    expect(saved.description, 'Lunch');

    await expenses.update(
      _expense(id: id, amount: 20.05, description: 'Updated lunch'),
    );
    expect((await expenses.getById(id))!.amount, 20.05);
    expect((await expenses.getById(id))!.description, 'Updated lunch');

    await expenses.delete(id);
    expect(await expenses.getById(id), isNull);
  });

  test(
    'filters by category, literal search, and exclusive date bound',
    () async {
      await expenses.create(
        _expense(
          description: 'Lunch 100%',
          category: 'Food',
          date: DateTime(2020, 12, 8, 10),
        ),
      );
      await expenses.create(
        _expense(
          description: 'Dinner',
          category: 'Food',
          date: DateTime(2020, 12, 8, 20),
        ),
      );
      await expenses.create(
        _expense(
          description: 'Bus',
          category: 'Travel',
          date: DateTime(2020, 12, 8, 12),
        ),
      );

      final found = await expenses.getAll(
        filter: ExpenseFilter(
          search: '100%',
          category: 'Food',
          dateFrom: DateTime(2020, 12, 8),
          dateBefore: DateTime(2020, 12, 9),
        ),
      );

      expect(found.map((expense) => expense.description), ['Lunch 100%']);
    },
  );

  test('summary and budget status use calendar month totals', () async {
    await expenses.create(
      _expense(amount: 15.25, category: 'Food', date: DateTime(2020, 12, 4)),
    );
    await expenses.create(
      _expense(amount: 10, category: 'Travel', date: DateTime(2020, 12, 8)),
    );
    await expenses.create(
      _expense(amount: 50, category: 'Food', date: DateTime(2020, 11, 30)),
    );

    final summary = await expenses.getSummary(
      period: SummaryPeriod.thisMonth,
      referenceDate: DateTime(2020, 12, 8),
    );
    expect(summary.totalAmount, 25.25);
    expect(summary.expenseCount, 2);
    expect(summary.amountByCategory, {'Food': 15.25, 'Travel': 10});

    await budgets.setMonthlyBudget(20, month: DateTime(2020, 12));
    final status = await budgets.getStatus(month: DateTime(2020, 12, 8));
    expect(status, isNotNull);
    expect(status!.isExceeded, isTrue);
    expect(status.remainingAmount, -5.25);
    expect(status.progress, 1);
  });

  test('today and week summaries use calendar-day boundaries', () async {
    await expenses.create(
      _expense(amount: 10, date: DateTime(2020, 12, 6, 12)),
    );
    await expenses.create(
      _expense(amount: 20, date: DateTime(2020, 12, 7, 12)),
    );
    await expenses.create(
      _expense(amount: 30, date: DateTime(2020, 12, 8, 12)),
    );
    await expenses.create(
      _expense(amount: 40, date: DateTime(2020, 12, 14, 12)),
    );

    final today = await expenses.getSummary(
      period: SummaryPeriod.today,
      referenceDate: DateTime(2020, 12, 8, 18),
    );
    final week = await expenses.getSummary(
      period: SummaryPeriod.thisWeek,
      referenceDate: DateTime(2020, 12, 8, 18),
    );

    expect(today.totalAmount, 30);
    expect(week.totalAmount, 50);
  });

  test('deleteAll removes every expense but keeps the monthly budget', () async {
    await expenses.create(_expense(description: 'A'));
    await expenses.create(_expense(description: 'B'));
    await budgets.setMonthlyBudget(5000);

    expect(await expenses.deleteAll(), 2);
    expect(await expenses.getAll(), isEmpty);
    expect(await budgets.getMonthlyBudget(), 5000);
    expect(await expenses.deleteAll(), 0);
  });

  test('account-scoped expenses and budgets do not leak', () async {
    final first = ExpenseRepository(database, userId: 101);
    final second = ExpenseRepository(database, userId: 202);
    final firstBudgets = BudgetRepository(database, userId: 101);
    final secondBudgets = BudgetRepository(database, userId: 202);

    await first.create(_expense(description: 'First account'));
    await firstBudgets.setMonthlyBudget(1000);

    expect(await second.getAll(), isEmpty);
    expect(await secondBudgets.getMonthlyBudget(), isNull);
  });

  test('rejects invalid expenses and reports missing updates', () async {
    await expectLater(
      expenses.create(_expense(amount: 0)),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      expenses.create(_expense(amount: 1.001)),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      expenses.create(
        _expense(date: DateTime.now().add(const Duration(days: 1))),
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      expenses.update(_expense(id: 999)),
      throwsA(isA<RecordNotFoundException>()),
    );
  });
}

ExpenseRecord _expense({
  int? id,
  String description = 'Lunch',
  double amount = 12.34,
  String category = 'Food',
  DateTime? date,
}) {
  return ExpenseRecord(
    id: id,
    description: description,
    amount: amount,
    category: category,
    paymentMethod: 'Cash',
    date: date ?? DateTime(2020, 12, 8, 12),
  );
}
