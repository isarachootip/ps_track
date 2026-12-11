import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:sqflite/sqflite.dart';

class NoteRepository {
  NoteRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<NoteItem>> getAllNotes({bool includeDeleted = false}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.notesTable,
      where: includeDeleted ? null : 'deleted_at IS NULL',
      orderBy: 'is_pinned DESC, updated_at DESC',
    );
    return rows.map(noteFromRow).toList();
  }

  Future<List<NoteItem>> getModifiedSince(DateTime? since) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.notesTable,
      where: since != null ? 'updated_at > ?' : null,
      whereArgs: since != null ? [since.toIso8601String()] : null,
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

  Future<void> upsertNotesBatch(List<NoteItem> notes) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final note in notes) {
        await txn.insert(
          AppDatabase.notesTable,
          noteToRow(note),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteNote(String id, {DateTime? now}) async {
    final db = await _appDatabase.database;
    final ts = (now ?? DateTime.now()).toIso8601String();
    await db.update(
      AppDatabase.notesTable,
      {'deleted_at': ts, 'updated_at': ts},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllNotes() async {
    final db = await _appDatabase.database;
    await db.delete(AppDatabase.notesTable);
  }

  static Map<String, Object?> noteToRow(NoteItem note) => <String, Object?>{
        'id': note.id,
        'title': note.title,
        'content': note.content,
        'is_pinned': note.isPinned ? 1 : 0,
        'color_index': note.colorIndex,
        'created_at': note.createdAt.toIso8601String(),
        'updated_at': note.updatedAt.toIso8601String(),
        'deleted_at': note.deletedAt?.toIso8601String(),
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
      deletedAt: row['deleted_at'] != null
          ? DateTime.parse(row['deleted_at']! as String)
          : null,
    );
  }
}
