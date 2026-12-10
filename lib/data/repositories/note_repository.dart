import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:sqflite/sqflite.dart';

class NoteRepository {
  NoteRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<NoteItem>> getAllNotes() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.notesTable,
      orderBy: 'is_pinned DESC, updated_at DESC',
    );
    return rows.map(noteFromRow).toList();
  }

  Future<void> upsertNote(NoteItem note) async {
    final db = await _appDatabase.database;
    await db.insert(
      AppDatabase.notesTable,
      noteToRow(note),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteNote(String id) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.notesTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Map<String, Object?> noteToRow(NoteItem note) => <String, Object?>{
        'id': note.id,
        'title': note.title,
        'content': note.content,
        'is_pinned': note.isPinned ? 1 : 0,
        'color_index': note.colorIndex,
        'created_at': note.createdAt.toIso8601String(),
        'updated_at': note.updatedAt.toIso8601String(),
      };

  static NoteItem noteFromRow(Map<String, Object?> row) {
    final rawColor = row['color_index'];
    return NoteItem(
      id: row['id']! as String,
      title: row['title']! as String,
      content: row['content']! as String,
      isPinned: (row['is_pinned']! as int) == 1,
      colorIndex: rawColor is int ? rawColor : 0,
      createdAt: DateTime.parse(row['created_at']! as String),
      updatedAt: DateTime.parse(row['updated_at']! as String),
    );
  }
}
