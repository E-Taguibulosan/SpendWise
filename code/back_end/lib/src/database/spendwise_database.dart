import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Opens and configures the app's local SQLite database.
///
/// Pass a [factory] and [databasePath] to use an in-memory database
/// in tests. Production callers can use the default platform database path.
class SpendWiseDatabase {
  SpendWiseDatabase({
    DatabaseFactory? factory,
    this.databasePath,
    this.databaseName = 'spendwise.db',
  }) : _databaseFactory = factory;

  final DatabaseFactory? _databaseFactory;
  final String? databasePath;
  final String databaseName;

  Database? _instance;
  Future<Database>? _opening;

  /// Returns the shared open database, opening it on first use.
  Future<Database> get database async {
    final existing = _instance;
    if (existing != null && existing.isOpen) {
      return existing;
    }

    return _opening ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final factory = _databaseFactory ?? databaseFactory;
    final resolvedPath =
        databasePath ??
        path.join(await factory.getDatabasesPath(), databaseName);

    try {
      final opened = await factory.openDatabase(
        resolvedPath,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: _createSchema,
          onUpgrade: _upgradeSchema,
        ),
      );
      _instance = opened;
      return opened;
    } finally {
      _opening = null;
    }
  }

  /// Closes the connection so tests or app shutdown can release resources.
  Future<void> close() async {
    final pending = _opening;
    if (pending != null) {
      await pending;
    }
    final existing = _instance;
    if (existing == null) return;

    await existing.close();
    _instance = null;
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL DEFAULT 0,
        description TEXT NOT NULL,
        amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
        category TEXT NOT NULL,
        payment_method TEXT NOT NULL,
        date_ms INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX expenses_date_idx ON expenses (date_ms DESC)',
    );
    await db.execute(
      'CREATE INDEX expenses_category_date_idx '
      'ON expenses (category, date_ms DESC)',
    );

    await db.execute('''
      CREATE TABLE monthly_budgets (
        user_id INTEGER NOT NULL,
        month_key TEXT NOT NULL,
        amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
        PRIMARY KEY (user_id, month_key)
      )
    ''');
  }

  Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      await db.execute('PRAGMA foreign_keys = OFF');
      await db.execute('''
        CREATE TABLE users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          password TEXT NOT NULL
        )
      ''');
      await db.execute(
        'ALTER TABLE expenses ADD COLUMN user_id INTEGER NOT NULL DEFAULT 0',
      );

      await db.execute('''
        CREATE TABLE monthly_budgets_v2 (
          user_id INTEGER NOT NULL,
          month_key TEXT NOT NULL,
          amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
          PRIMARY KEY (user_id, month_key)
        )
      ''');
      await db.execute('''
        INSERT INTO monthly_budgets_v2 (user_id, month_key, amount_cents)
        SELECT 0, month_key, amount_cents FROM monthly_budgets
      ''');
      await db.execute('DROP TABLE monthly_budgets');
      await db.execute(
        'ALTER TABLE monthly_budgets_v2 RENAME TO monthly_budgets',
      );
      await db.execute('PRAGMA foreign_keys = ON');
    }
  }
}
