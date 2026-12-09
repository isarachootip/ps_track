import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.customPath})
      : _factory = factory ?? databaseFactory;

  static const int _schemaVersion = 1;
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
        reminder_offset_minutes INTEGER,
        notification_id INTEGER NOT NULL,
        is_completed INTEGER NOT NULL,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_tasks_scheduled_date ON $tasksTable(scheduled_date)
    ''');

    await db.execute('''
      CREATE TABLE $notesTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        is_pinned INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
