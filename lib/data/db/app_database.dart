import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.customPath})
      : _factory = factory ?? databaseFactory;

  static const int _schemaVersion = 8;
  static const String tasksTable = 'tasks';
  static const String notesTable = 'notes';
  static const String syncMetaTable = 'sync_meta';
  static const String personalTemplatesTable = 'personal_templates';
  static const String personalTemplateDraftsTable = 'personal_template_drafts';
  static const String personalTemplateManualItemsTable =
      'personal_template_manual_items';

  final DatabaseFactory _factory;
  final String? customPath;
  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    final dbPath = customPath ??
        p.join(await _factory.getDatabasesPath(), 'ps_track.db');

    _database = await _factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tasksTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        scheduled_date TEXT,
        start_minutes INTEGER,
        end_minutes INTEGER,
        repeat_rule TEXT NOT NULL,
        repeat_end_date TEXT,
        repeat_weekdays TEXT,
        recurrence_group_id TEXT,
        personal_template_id TEXT,
        reminder_offset_minutes INTEGER,
        notification_id INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        is_completed INTEGER NOT NULL,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tasks_scheduled_date ON $tasksTable(scheduled_date)',
    );
    await db.execute(
      'CREATE INDEX idx_tasks_recurrence_group ON $tasksTable(recurrence_group_id)',
    );

    await db.execute('''
      CREATE TABLE $notesTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        is_pinned INTEGER NOT NULL,
        color_index INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await _createSyncMetaTable(db);
    await _createPersonalTemplateTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE $tasksTable ADD COLUMN repeat_end_date TEXT',
      );
      await db.execute(
        'ALTER TABLE $tasksTable ADD COLUMN recurrence_group_id TEXT',
      );
      await db.execute(
        'CREATE INDEX idx_tasks_recurrence_group ON $tasksTable(recurrence_group_id)',
      );
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE $tasksTable ADD COLUMN repeat_weekdays TEXT',
      );
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE $notesTable ADD COLUMN color_index INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 5) {
      await db.execute(
        "ALTER TABLE $tasksTable ADD COLUMN status TEXT NOT NULL DEFAULT 'open'",
      );
      await db.execute(
        "UPDATE $tasksTable SET status = 'completed' WHERE is_completed = 1",
      );
      await db.execute('ALTER TABLE $tasksTable ADD COLUMN deleted_at TEXT');
      await db.execute('ALTER TABLE $notesTable ADD COLUMN deleted_at TEXT');
      await _createSyncMetaTable(db);
    }
    if (oldVersion < 6) {
      await _createPersonalTemplateTables(db);
    }
    if (oldVersion < 7) {
      await db.execute(
        'ALTER TABLE $tasksTable ADD COLUMN personal_template_id TEXT',
      );
    }
    if (oldVersion < 8) {
      await _createManualOrderItemsTable(db);
    }
  }

  Future<void> _createManualOrderItemsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $personalTemplateManualItemsTable (
        id TEXT PRIMARY KEY,
        template_id TEXT NOT NULL,
        name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_manual_items_tpl ON $personalTemplateManualItemsTable(template_id, sort_order)',
    );
  }

  Future<void> _createPersonalTemplateTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $personalTemplatesTable (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT '',
        description TEXT,
        items_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $personalTemplateDraftsTable (
        template_id TEXT NOT NULL,
        item_id TEXT NOT NULL,
        quantity REAL NOT NULL,
        PRIMARY KEY (template_id, item_id)
      )
    ''');
    await _createManualOrderItemsTable(db);
  }

  Future<void> _createSyncMetaTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $syncMetaTable (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<String?> getSyncMeta(String key) async {
    final db = await database;
    final rows = await db.query(
      syncMetaTable,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSyncMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      syncMetaTable,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSyncMeta(String key) async {
    final db = await database;
    await db.delete(syncMetaTable, where: 'key = ?', whereArgs: [key]);
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
