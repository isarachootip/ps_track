import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.customPath})
      : _factory = factory ?? databaseFactory;

  static const int _schemaVersion = 4;
  static const String tasksTable = 'tasks';
  static const String notesTable = 'notes';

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
        reminder_offset_minutes INTEGER,
        notification_id INTEGER NOT NULL,
        is_completed INTEGER NOT NULL,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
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
        updated_at TEXT NOT NULL
      )
    ''');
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
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
