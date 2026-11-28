import '../models/expense.dart';

/// Set to true to see sample expenses (cards, totals, budget warning).
/// Set to false to see the empty state from the Figma design.
const bool useDummyData = true;

/// TEMPORARY. Lower this (for example 2500) to test the "nearly used" and
/// "over budget" states when useDummyData is true.
const double dummyMonthlyBudget = 10000;

DateTime _ago({int days = 0, int minutes = 0}) =>
    DateTime.now().subtract(Duration(days: days, minutes: minutes));

final List<Expense> _sampleExpenses = [
  Expense(
      id: 1,
      description: 'Lunch at canteen',
      amount: 120,
      category: 'Food and Drinks',
      paymentMethod: 'Cash',
      date: _ago(minutes: 30)),
  Expense(
      id: 2,
      description: 'Jeepney fare',
      amount: 40,
      category: 'Transportation',
      paymentMethod: 'GCash',
      date: _ago(minutes: 90)),
  Expense(
      id: 3,
      description: 'Notebook and pens',
      amount: 185,
      category: 'School Expenses',
      paymentMethod: 'Cash',
      date: _ago(days: 1)),
  Expense(
      id: 4,
      description: 'Meralco bill',
      amount: 1250,
      category: 'Bills and Utilities',
      paymentMethod: 'GCash',
      date: _ago(days: 2)),
  Expense(
      id: 5,
      description: 'Movie ticket',
      amount: 280,
      category: 'Entertainment',
      paymentMethod: 'Debit Card',
      date: _ago(days: 3)),
  Expense(
      id: 6,
      description: 'Vitamins',
      amount: 320,
      category: 'Health',
      paymentMethod: 'Cash',
      date: _ago(days: 4)),
];

/// The list every screen reads from. (Backend dev: replace with database data.)
final List<Expense> dummyExpenses =
    useDummyData ? _sampleExpenses : <Expense>[];