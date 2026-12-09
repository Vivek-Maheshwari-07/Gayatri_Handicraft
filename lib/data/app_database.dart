import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the local SQLite database.
///
/// Rules used in every table:
/// * money columns end in `_paise` and hold integers,
/// * dates are text in `yyyy-MM-dd` form,
/// * `created_at` is milliseconds since epoch.
class AppDatabase {
  AppDatabase._();

  static const int version = 1;
  static const String fileName = 'gayatri_handicraft.db';

  /// Opens the app database. Pass [factory] and [path] in tests
  /// (for example `databaseFactoryFfi` with `inMemoryDatabasePath`).
  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), fileName);
    return f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          final batch = db.batch();
          for (final statement in schemaV1) {
            batch.execute(statement);
          }
          await batch.commit(noResult: true);
        },
      ),
    );
  }

  /// Full schema. Later versions add `onUpgrade` steps, never edit this list
  /// for databases that already exist.
  static const List<String> schemaV1 = [
    // ---- Karigars -------------------------------------------------------
    '''
    CREATE TABLE karigars (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      phone TEXT NOT NULL DEFAULT '',
      area TEXT NOT NULL DEFAULT '',
      notes TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL
    )''',

    // ---- Lots (one lot = one bill) ---------------------------------------
    '''
    CREATE TABLE lots (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      karigar_id INTEGER NOT NULL REFERENCES karigars(id) ON DELETE RESTRICT,
      bill_no TEXT NOT NULL,
      issue_date TEXT NOT NULL,
      due_date TEXT,
      raw_material_paise INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_lots_karigar ON lots(karigar_id, issue_date)',

    // Item lines inside a lot: purse / kurti / coat suit / other.
    '''
    CREATE TABLE lot_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      lot_id INTEGER NOT NULL REFERENCES lots(id) ON DELETE CASCADE,
      category TEXT NOT NULL DEFAULT 'purse'
        CHECK (category IN ('purse','kurti','coat_suit','other')),
      name TEXT NOT NULL,
      variety TEXT NOT NULL DEFAULT '',
      size TEXT NOT NULL DEFAULT '',
      qty_issued INTEGER NOT NULL CHECK (qty_issued > 0),
      rate_paise INTEGER NOT NULL CHECK (rate_paise >= 0)
    )''',
    'CREATE INDEX idx_lot_items_lot ON lot_items(lot_id)',

    // ---- Receipts (pieces coming back, one per day) ----------------------
    '''
    CREATE TABLE receipts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      lot_id INTEGER NOT NULL REFERENCES lots(id) ON DELETE CASCADE,
      receipt_date TEXT NOT NULL,
      notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_receipts_lot ON receipts(lot_id, receipt_date)',

    // good = paid, repair = goes back to karigar (still pending),
    // waste = not paid.
    '''
    CREATE TABLE receipt_lines (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      receipt_id INTEGER NOT NULL REFERENCES receipts(id) ON DELETE CASCADE,
      lot_item_id INTEGER NOT NULL REFERENCES lot_items(id) ON DELETE CASCADE,
      good_qty INTEGER NOT NULL DEFAULT 0 CHECK (good_qty >= 0),
      repair_qty INTEGER NOT NULL DEFAULT 0 CHECK (repair_qty >= 0),
      waste_qty INTEGER NOT NULL DEFAULT 0 CHECK (waste_qty >= 0),
      defect_reason TEXT NOT NULL DEFAULT ''
    )''',
    'CREATE INDEX idx_receipt_lines_receipt ON receipt_lines(receipt_id)',
    'CREATE INDEX idx_receipt_lines_item ON receipt_lines(lot_item_id)',

    // ---- Karigar money ---------------------------------------------------
    '''
    CREATE TABLE payments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      karigar_id INTEGER NOT NULL REFERENCES karigars(id) ON DELETE RESTRICT,
      lot_id INTEGER REFERENCES lots(id) ON DELETE SET NULL,
      pay_date TEXT NOT NULL,
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      mode TEXT NOT NULL DEFAULT 'cash' CHECK (mode IN ('cash','upi')),
      notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_payments_karigar ON payments(karigar_id, pay_date)',

    // Penalty reduces what is owed to the karigar, bonus increases it.
    '''
    CREATE TABLE adjustments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      karigar_id INTEGER NOT NULL REFERENCES karigars(id) ON DELETE RESTRICT,
      lot_id INTEGER REFERENCES lots(id) ON DELETE SET NULL,
      adj_date TEXT NOT NULL,
      kind TEXT NOT NULL CHECK (kind IN ('penalty','bonus')),
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      reason TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_adjustments_karigar ON adjustments(karigar_id, adj_date)',

    // ---- Helpers (shop / godown, paid per hour) --------------------------
    '''
    CREATE TABLE helpers (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      phone TEXT NOT NULL DEFAULT '',
      rate_per_hour_paise INTEGER NOT NULL DEFAULT 0 CHECK (rate_per_hour_paise >= 0),
      notes TEXT NOT NULL DEFAULT '',
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL
    )''',

    // The rate is copied into each row so a later rate change does not
    // rewrite old days.
    '''
    CREATE TABLE helper_hours (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      helper_id INTEGER NOT NULL REFERENCES helpers(id) ON DELETE RESTRICT,
      work_date TEXT NOT NULL,
      hours REAL NOT NULL DEFAULT 0 CHECK (hours >= 0),
      overtime_hours REAL NOT NULL DEFAULT 0 CHECK (overtime_hours >= 0),
      rate_paise INTEGER NOT NULL CHECK (rate_paise >= 0),
      notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_helper_hours_helper ON helper_hours(helper_id, work_date)',

    '''
    CREATE TABLE helper_payments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      helper_id INTEGER NOT NULL REFERENCES helpers(id) ON DELETE RESTRICT,
      pay_date TEXT NOT NULL,
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      mode TEXT NOT NULL DEFAULT 'cash' CHECK (mode IN ('cash','upi')),
      notes TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL
    )''',
    'CREATE INDEX idx_helper_payments_helper ON helper_payments(helper_id, pay_date)',

    // ---- Shop settings (name, phone, address, logo path) -----------------
    '''
    CREATE TABLE settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )''',
    "INSERT INTO settings(key, value) VALUES ('shop_name', 'Gayatri Handicraft')",
    "INSERT INTO settings(key, value) VALUES ('shop_phone', '6352077465')",
    "INSERT INTO settings(key, value) VALUES ('shop_address', '')",
  ];
}
