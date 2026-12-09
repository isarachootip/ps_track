import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/backup_repository.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/domain/models/backup_payload.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late TaskRepository taskRepo;
  late NoteRepository noteRepo;
  late BackupRepository backupRepo;

  setUp(() {
    appDb = AppDatabase(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    taskRepo = TaskRepository(appDb);
    noteRepo = NoteRepository(appDb);
    backupRepo = BackupRepository(appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('merge mode keeps newer local item and adds missing incoming item', () async {
    final tOld = DateTime.utc(2026, 12, 9, 8, 0);
    final tNew = DateTime.utc(2026, 12, 9, 10, 0);

    await taskRepo.upsertTask(
      TaskItem(
        id: 'shared',
        title: 'Local Newer',
        notificationId: 1,
        createdAt: tOld,
        updatedAt: tNew,
      ),
    );

    final incoming = BackupPayload(
      schemaVersion: 1,
      exportedAt: tNew,
      tasks: [
        TaskItem(
          id: 'shared',
          title: 'Incoming Older',
          notificationId: 1,
          createdAt: tOld,
          updatedAt: tOld,
        ),
        TaskItem(
          id: 'new-from-backup',
          title: 'Added',
          notificationId: 2,
          createdAt: tOld,
          updatedAt: tOld,
        ),
      ],
      notes: [
        NoteItem(
          id: 'n-1',
          title: 'Restored Note',
          content: 'Hello',
          createdAt: tOld,
          updatedAt: tOld,
        ),
      ],
    );

    await backupRepo.importPayload(incoming, ImportMode.merge);

    final tasks = await taskRepo.getAllTasks();
    expect(tasks.length, 2);
    expect((await taskRepo.getTaskById('shared'))?.title, 'Local Newer');
    expect((await taskRepo.getTaskById('new-from-backup'))?.title, 'Added');
    expect((await noteRepo.getAllNotes()).length, 1);
  });

  test('replace mode wipes existing data and inserts incoming payload', () async {
    final now = DateTime.utc(2026, 12, 9, 8, 0);
    await taskRepo.upsertTask(
      TaskItem(
        id: 'old-local',
        title: 'Will be deleted',
        notificationId: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final incoming = BackupPayload(
      schemaVersion: 1,
      exportedAt: now,
      tasks: [
        TaskItem(
          id: 'fresh',
          title: 'Fresh Task',
          notificationId: 2,
          createdAt: now,
          updatedAt: now,
        ),
      ],
      notes: const [],
    );

    await backupRepo.importPayload(incoming, ImportMode.replace);

    final exported = await backupRepo.exportPayload(now: now);
    expect(exported.tasks.map((t) => t.id), ['fresh']);
    expect(exported.notes, isEmpty);
  });
}
