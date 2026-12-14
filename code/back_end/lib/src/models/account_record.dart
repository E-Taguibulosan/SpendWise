class AccountRecord {
  const AccountRecord({
    required this.id,
    required this.name,
    required this.email,
  });

  final int id;
  final String name;
  final String email;

  factory AccountRecord.fromDatabaseMap(Map<String, Object?> map) {
    return AccountRecord(
      id: map['id'] as int,
      name: map['name'] as String,
      email: map['email'] as String,
    );
  }
}
