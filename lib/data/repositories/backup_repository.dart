import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/domain/models/backup_payload.dart';
import 'package:sqflite/sqflite.dart';

class BackupRepository {
  BackupRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<BackupPayload> exportPayload({DateTime? now}) async {
    final db = await _appDatabase.database;
    final taskRows = await db.query(AppDatabase.tasksTable);
    final noteRows = await db.query(AppDatabase.notesTable);

    return BackupPayload(
      schemaVersion: BackupPayload.currentSchemaVersion,
      exportedAt: (now ?? DateTime.now()).toUtc(),
      tasks: taskRows.map(TaskRepository.taskFromRow).toList(),
      notes: noteRows.map(NoteRepository.noteFromRow).toList(),
    );
  }

  Future<void> importPayload(BackupPayload payload, ImportMode mode) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      if (mode == ImportMode.replace) {
        await txn.delete(AppDatabase.tasksTable);
        await txn.delete(AppDatabase.notesTable);
        for (final task in payload.tasks) {
          await txn.insert(
            AppDatabase.tasksTable,
            TaskRepository.taskToRow(task),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final note in payload.notes) {
          await txn.insert(
            AppDatabase.notesTable,
            NoteRepository.noteToRow(note),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        return;
      }

      // Merge mode: insert missing items or update only if incoming is newer.
      final existingTaskRows = await txn.query(
        AppDatabase.tasksTable,
        columns: ['id', 'updated_at'],
      );
      final existingTaskTimes = {
        for (final row in existingTaskRows)
          row['id']! as String: DateTime.parse(row['updated_at']! as String),
      };

      for (final task in payload.tasks) {
        final existingUpdatedAt = existingTaskTimes[task.id];
        if (existingUpdatedAt == null ||
            task.updatedAt.isAfter(existingUpdatedAt)) {
          await txn.insert(
            AppDatabase.tasksTable,
            TaskRepository.taskToRow(task),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      final existingNoteRows = await txn.query(
        AppDatabase.notesTable,
        columns: ['id', 'updated_at'],
      );
      final existingNoteTimes = {
        for (final row in existingNoteRows)
          row['id']! as String: DateTime.parse(row['updated_at']! as String),
      };

      for (final note in payload.notes) {
        final existingUpdatedAt = existingNoteTimes[note.id];
        if (existingUpdatedAt == null ||
            note.updatedAt.isAfter(existingUpdatedAt)) {
          await txn.insert(
            AppDatabase.notesTable,
            NoteRepository.noteToRow(note),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }
}
