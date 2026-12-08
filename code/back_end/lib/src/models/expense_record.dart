/// Expense data used by the backend, independent of Flutter widgets.
///
/// Monetary values are exposed as a [double] for convenient UI use but are
/// persisted as integer cents to avoid floating-point arithmetic in SQLite.
class ExpenseRecord {
  const ExpenseRecord({
    this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.paymentMethod,
    required this.date,
  });

  final int? id;
  final String description;
  final double amount;
  final String category;
  final String paymentMethod;
  final DateTime date;

  /// Converts a database row into a domain object.
  factory ExpenseRecord.fromDatabaseMap(Map<String, Object?> map) {
    return ExpenseRecord(
      id: map['id'] as int,
      description: map['description'] as String,
      amount: (map['amount_cents'] as int) / 100,
      category: map['category'] as String,
      paymentMethod: map['payment_method'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(map['date_ms'] as int),
    );
  }

  /// Converts the record to SQLite column names and storage types.
  Map<String, Object?> toDatabaseMap() => {
    if (id != null) 'id': id,
    'description': description.trim(),
    'amount_cents': (amount * 100).round(),
    'category': category.trim(),
    'payment_method': paymentMethod.trim(),
    'date_ms': date.millisecondsSinceEpoch,
  };
}
