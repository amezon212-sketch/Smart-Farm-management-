
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class FarmDb {
  FarmDb._();
  static final FarmDb instance = FarmDb._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(
      join(root, 'farm_manager.db'),
      version: 2,
      onCreate: _createV2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _upgradeToV2(db);
      },
    );
    return _db!;
  }

  Future<void> _createV2(Database db, int version) async {
    await db.execute('''CREATE TABLE farms(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      owner_user_id INTEGER,
      created_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE TABLE app_users(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      display_name TEXT NOT NULL,
      email TEXT,
      phone TEXT,
      created_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE TABLE farm_members(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      farm_id INTEGER NOT NULL,
      user_id INTEGER NOT NULL,
      role TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'active',
      joined_at TEXT NOT NULL,
      UNIQUE(farm_id, user_id)
    )''');
    await db.execute('''CREATE TABLE activity_logs(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      farm_id INTEGER NOT NULL,
      user_id INTEGER,
      action TEXT NOT NULL,
      entity_type TEXT,
      entity_id INTEGER,
      created_at TEXT NOT NULL
    )''');

    final now = DateTime.now().toIso8601String();
    await db.insert('app_users', {
      'id': 1, 'display_name': 'ผู้ดูแลฟาร์ม', 'created_at': now,
    });
    await db.insert('farms', {
      'id': 1, 'name': 'ฟาร์มของฉัน', 'owner_user_id': 1, 'created_at': now,
    });
    await db.insert('farm_members', {
      'farm_id': 1, 'user_id': 1, 'role': 'owner', 'status': 'active', 'joined_at': now,
    });
    await _createFarmTables(db);
  }

  Future<void> _createFarmTables(Database db) async {
    await db.execute('''CREATE TABLE plots(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL DEFAULT 1,
      name TEXT NOT NULL, area REAL, location TEXT, created_at TEXT
    )''');
    await db.execute('''CREATE TABLE planting_cycles(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL DEFAULT 1,
      crop_name TEXT, plot_name TEXT, plant_date TEXT, expected_harvest TEXT, created_at TEXT
    )''');
    await db.execute('''CREATE TABLE transactions(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL DEFAULT 1,
      type TEXT, title TEXT, amount REAL, date TEXT, created_at TEXT
    )''');
    await db.execute('''CREATE TABLE tasks(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL DEFAULT 1,
      title TEXT, due_date TEXT, notes TEXT, done INTEGER DEFAULT 0, created_at TEXT
    )''');
    await db.execute('''CREATE TABLE harvests(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL DEFAULT 1,
      crop_name TEXT, quantity REAL, unit TEXT, date TEXT, created_at TEXT
    )''');
    await db.execute('''CREATE TABLE devices(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL DEFAULT 1,
      name TEXT, category TEXT, protocol TEXT, is_on INTEGER DEFAULT 0, location TEXT, created_at TEXT
    )''');
  }

  Future<void> _upgradeToV2(Database db) async {
    final now = DateTime.now().toIso8601String();
    await db.execute('''CREATE TABLE farms(
      id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
      owner_user_id INTEGER, created_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE TABLE app_users(
      id INTEGER PRIMARY KEY AUTOINCREMENT, display_name TEXT NOT NULL,
      email TEXT, phone TEXT, created_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE TABLE farm_members(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL,
      user_id INTEGER NOT NULL, role TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'active', joined_at TEXT NOT NULL,
      UNIQUE(farm_id, user_id)
    )''');
    await db.execute('''CREATE TABLE activity_logs(
      id INTEGER PRIMARY KEY AUTOINCREMENT, farm_id INTEGER NOT NULL,
      user_id INTEGER, action TEXT NOT NULL, entity_type TEXT,
      entity_id INTEGER, created_at TEXT NOT NULL
    )''');
    await db.insert('app_users', {'id': 1, 'display_name': 'ผู้ดูแลฟาร์ม', 'created_at': now});
    await db.insert('farms', {'id': 1, 'name': 'ฟาร์มของฉัน', 'owner_user_id': 1, 'created_at': now});
    await db.insert('farm_members', {
      'farm_id': 1, 'user_id': 1, 'role': 'owner', 'status': 'active', 'joined_at': now,
    });
    for (final table in ['plots', 'planting_cycles', 'transactions', 'tasks', 'harvests', 'devices']) {
      await db.execute('ALTER TABLE $table ADD COLUMN farm_id INTEGER NOT NULL DEFAULT 1');
      await db.execute('ALTER TABLE $table ADD COLUMN created_at TEXT');
      await db.execute('UPDATE $table SET created_at = ? WHERE created_at IS NULL', [now]);
    }
  }

  Future<List<Map<String, dynamic>>> list(String table) async =>
      (await database).query(table, where: 'farm_id = ?', whereArgs: [1], orderBy: 'id DESC');

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final values = Map<String, dynamic>.from(data);
    values['farm_id'] = 1;
    values.putIfAbsent('created_at', () => DateTime.now().toIso8601String());
    return (await database).insert(table, values);
  }

  Future<int> update(String table, int id, Map<String, dynamic> data) async =>
      (await database).update(table, data, where: 'id = ? AND farm_id = ?', whereArgs: [id, 1]);

  Future<int> delete(String table, int id) async =>
      (await database).delete(table, where: 'id = ? AND farm_id = ?', whereArgs: [id, 1]);

  Future<Map<String, dynamic>> farmProfile() async {
    final rows = await (await database).query('farms', where: 'id = ?', whereArgs: [1], limit: 1);
    return rows.isEmpty ? {'name': 'ฟาร์มของฉัน'} : rows.first;
  }

  Future<void> updateFarmName(String name) async {
    await (await database).update('farms', {'name': name.trim()}, where: 'id = ?', whereArgs: [1]);
  }

  Future<Map<String, dynamic>> stats() async {
    final db = await database;
    final p = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM plots WHERE farm_id=1')) ?? 0;
    final c = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM planting_cycles WHERE farm_id=1')) ?? 0;
    final t = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM tasks WHERE farm_id=1 AND done=0')) ?? 0;
    final e = await db.rawQuery("SELECT COALESCE(SUM(amount),0) AS total FROM transactions WHERE farm_id=1 AND type='expense'");
    return {'plots': p, 'crops': c, 'tasks': t, 'expenses': e.first['total'] ?? 0};
  }
}
