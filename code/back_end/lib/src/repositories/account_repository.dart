import '../database/spendwise_database.dart';
import '../models/account_record.dart';

class AccountRepository {
  const AccountRepository(this._database);

  final SpendWiseDatabase _database;

  Future<AccountRecord> create({
    required String name,
    required String email,
    required String password,
  }) async {
    final db = await _database.database;
    final id = await db.insert('users', {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    return AccountRecord(id: id, name: name.trim(), email: email.trim().toLowerCase());
  }

  Future<AccountRecord?> findByEmail(String email) async {
    final rows = await (await _database.database).query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isEmpty ? null : AccountRecord.fromDatabaseMap(rows.first);
  }

  Future<AccountRecord?> authenticate({
    required String email,
    required String password,
  }) async {
    final rows = await (await _database.database).query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email.trim().toLowerCase(), password],
      limit: 1,
    );
    return rows.isEmpty ? null : AccountRecord.fromDatabaseMap(rows.first);
  }
}
