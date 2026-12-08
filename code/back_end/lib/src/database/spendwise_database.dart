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
          version: 1,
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
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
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
        month_key TEXT PRIMARY KEY,
        amount_cents INTEGER NOT NULL CHECK (amount_cents > 0)
      )
    ''');
  }

  Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Future schema revisions should be applied incrementally here.
    if (oldVersion < 1 && newVersion >= 1) {
      await _createSchema(db, newVersion);
    }
  }
}
