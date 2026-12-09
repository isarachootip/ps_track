import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late TaskRepository repo;

  setUp(() {
    appDb = AppDatabase(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    repo = TaskRepository(appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('upserts, fetches, updates, and deletes tasks', () async {
    final now = DateTime.utc(2026, 12, 9, 8, 0);
    final task = TaskItem(
      id: 't-1',
      title: 'Read book',
      scheduledDate: DateTime(2026, 12, 9),
      startMinutes: 540,
      endMinutes: 600,
      repeatRule: RepeatRule.daily,
      reminderOffsetMinutes: 15,
      notificationId: 42,
      createdAt: now,
      updatedAt: now,
    );

    await repo.upsertTask(task);
    expect(await repo.getAllTasks(), [task]);

    final updated = task.copyWith(title: 'Read Flutter book');
    await repo.upsertTask(updated);
    expect((await repo.getTaskById('t-1'))?.title, 'Read Flutter book');

    await repo.deleteTask('t-1');
    expect(await repo.getAllTasks(), isEmpty);
  });

  test('completeRecurringTask saves completed snapshot and next occurrence', () async {
    final now = DateTime.utc(2026, 12, 9, 8, 0);
    final current = TaskItem(
      id: 'rec-1',
      title: 'Workout',
      scheduledDate: DateTime(2026, 12, 9),
      repeatRule: RepeatRule.daily,
      notificationId: 100,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertTask(current);

    final completed = current.copyWith(
      id: 'rec-1-done',
      repeatRule: RepeatRule.none,
      isCompleted: true,
      completedAt: now,
      notificationId: 101,
    );
    final next = current.copyWith(
      scheduledDate: DateTime(2026, 12, 10),
      updatedAt: now.add(const Duration(seconds: 1)),
    );

    await repo.completeRecurringTask(
      current: current,
      completedRecord: completed,
      nextOccurrence: next,
    );

    final all = await repo.getAllTasks();
    expect(all.length, 2);
    expect((await repo.getTaskById('rec-1'))?.scheduledDate, DateTime(2026, 12, 10));
    expect((await repo.getTaskById('rec-1-done'))?.isCompleted, isTrue);
  });
}
