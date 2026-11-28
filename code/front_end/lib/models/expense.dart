/// One expense record.
/// SHARED with the Backend dev: toMap/fromMap are ready for SQLite (sqflite).
class Expense {
  final int? id; // null until saved in the database
  final String description;
  final double amount;
  final String category; // must match a name in expenseCategories
  final String paymentMethod; // Cash, GCash, or Debit Card
  final DateTime date;

  const Expense({
    this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.paymentMethod,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'description': description,
        'amount': amount,
        'category': category,
        'paymentMethod': paymentMethod,
        'date': date.toIso8601String(),
      };

  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map['id'] as int?,
        description: map['description'] as String,
        amount: (map['amount'] as num).toDouble(),
        category: map['category'] as String,
        paymentMethod: map['paymentMethod'] as String,
        date: DateTime.parse(map['date'] as String),
      );
}