import 'package:flutter_test/flutter_test.dart';
import 'package:front_end/data/expense_store.dart';
import 'package:front_end/models/expense.dart';
import 'package:spendwise_backend/spendwise_backend.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Integration tests: front-end ExpenseStore <-> backend repositories <-> SQLite.
void main() {
  late SpendWiseDatabase database;
  late ExpenseStore store;

  setUpAll(() => sqfliteFfiInit());

  setUp(() async {
    database = SpendWiseDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    store = ExpenseStore(database);
    await store.load();
  });

  tearDown(() => database.close());

  Expense expense({
    int? id,
    String description = 'Lunch at canteen',
    double amount = 120,
    String category = 'Food and Drinks',
    DateTime? date,
  }) =>
      Expense(
        id: id,
        description: description,
        amount: amount,
        category: category,
        paymentMethod: 'Cash',
        date: date ?? DateTime.now().subtract(const Duration(minutes: 5)),
      );

  test('starts empty with no budget', () {
    expect(store.expenses, isEmpty);
    expect(store.monthlyBudget, isNull);
  });

  test('add saves an expense with an id and keeps newest first', () async {
    await store.add(expense(
        description: 'Older', date: DateTime.now().subtract(const Duration(days: 2))));
    await store.add(expense(description: 'Newer'));

    expect(store.expenses.map((e) => e.description), ['Newer', 'Older']);
    expect(store.expenses.every((e) => e.id != null), isTrue);
  });

  test('update changes the saved values', () async {
    await store.add(expense());
    final saved = store.expenses.single;

    await store.update(expense(
        id: saved.id, description: 'Dinner', amount: 99.5, category: 'Others'));

    final updated = store.expenses.single;
    expect(updated.description, 'Dinner');
    expect(updated.amount, 99.5);
    expect(updated.category, 'Others');
  });

  test('delete removes one expense; unknown id is reported', () async {
    await store.add(expense(description: 'A'));
    await store.add(expense(description: 'B'));
    final idToDelete =
        store.expenses.firstWhere((e) => e.description == 'A').id!;

    await store.delete(idToDelete);
    expect(store.expenses.map((e) => e.description), ['B']);

    await expectLater(
        store.delete(9999), throwsA(isA<RecordNotFoundException>()));
  });

  test('invalid expenses are rejected and nothing is saved', () async {
    await expectLater(store.add(expense(amount: 0)),
        throwsA(isA<ValidationException>()));
    await expectLater(store.add(expense(amount: -5)),
        throwsA(isA<ValidationException>()));
    await expectLater(store.add(expense(description: '   ')),
        throwsA(isA<ValidationException>()));
    await expectLater(
        store.add(expense(date: DateTime.now().add(const Duration(days: 1)))),
        throwsA(isA<ValidationException>()));
    await expectLater(store.add(expense(amount: 10.555)),
        throwsA(isA<ValidationException>()));

    expect(store.expenses, isEmpty);
  });

  test('deleteAll clears expenses but keeps the budget', () async {
    await store.add(expense());
    await store.setMonthlyBudget(5000);

    await store.deleteAll();

    expect(store.expenses, isEmpty);
    expect(store.monthlyBudget, 5000);
  });

  test('budget can be set, replaced and validated', () async {
    await store.setMonthlyBudget(5000);
    expect(store.monthlyBudget, 5000);

    await store.setMonthlyBudget(7500.50);
    expect(store.monthlyBudget, 7500.50);

    await expectLater(store.setMonthlyBudget(0),
        throwsA(isA<ValidationException>()));
    await expectLater(store.setMonthlyBudget(-1),
        throwsA(isA<ValidationException>()));
    await expectLater(store.setMonthlyBudget(double.nan),
        throwsA(isA<ValidationException>()));
    expect(store.monthlyBudget, 7500.50); // failed saves change nothing
  });

  test('data survives a restart (new store, same database)', () async {
    await store.add(expense(description: 'Persisted'));
    await store.setMonthlyBudget(3000);

    final restarted = ExpenseStore(database);
    await restarted.load();

    expect(restarted.expenses.single.description, 'Persisted');
    expect(restarted.monthlyBudget, 3000);
  });

  test('switching users loads only that account data', () async {
    await store.switchUser(101);
    await store.add(expense(description: 'User 101 expense'));
    await store.setMonthlyBudget(1000);

    await store.switchUser(202);
    expect(store.expenses, isEmpty);
    expect(store.monthlyBudget, isNull);

    await store.add(expense(description: 'User 202 expense'));
    await store.setMonthlyBudget(2000);

    await store.switchUser(101);
    expect(store.expenses.single.description, 'User 101 expense');
    expect(store.monthlyBudget, 1000);
  });

  test('list handed to the UI cannot be modified directly', () async {
    await store.add(expense());
    expect(() => store.expenses.clear(), throwsUnsupportedError);
  });
}
