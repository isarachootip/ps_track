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
      repeatRule: RepeatRule.weeklyDays,
      repeatEndDate: DateTime(2026, 12, 12),
      repeatWeekdays: const [1, 3, 5],
      recurrenceGroupId: 'grp-1',
      personalTemplateId: 'tpl-raw1',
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

  test('batch inserts and deletes recurring series from a given date', () async {
    final now = DateTime.utc(2026, 12, 9, 8, 0);
    final series = [
      for (var day = 9; day <= 12; day++)
        TaskItem(
          id: 'd-$day',
          title: 'Take meds',
          scheduledDate: DateTime(2026, 12, day),
          repeatRule: RepeatRule.daily,
          repeatEndDate: DateTime(2026, 12, 12),
          recurrenceGroupId: 'meds-grp',
          notificationId: day,
          createdAt: now,
          updatedAt: now,
        ),
    ];

    await repo.upsertTasksBatch(series);
    expect((await repo.getAllTasks()).length, 4);

    final removed = await repo.deleteTaskSeriesFromDate(
      'meds-grp',
      DateTime(2026, 12, 11),
    );
    expect(removed.map((t) => t.id), ['d-11', 'd-12']);
    expect(
      (await repo.getAllTasks()).map((t) => t.id),
      unorderedEquals(['d-9', 'd-10']),
    );
  });
}
