import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:sqflite/sqflite.dart';

class TaskRepository {
  TaskRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<TaskItem>> getAllTasks() async {
    final db = await _appDatabase.database;
    final rows = await db.query(AppDatabase.tasksTable);
    return rows.map(taskFromRow).toList();
  }

  Future<TaskItem?> getTaskById(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tasksTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return taskFromRow(rows.first);
  }

  Future<void> upsertTask(TaskItem task) async {
    final db = await _appDatabase.database;
    await db.insert(
      AppDatabase.tasksTable,
      taskToRow(task),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertTasksBatch(List<TaskItem> tasks) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final task in tasks) {
        await txn.insert(
          AppDatabase.tasksTable,
          taskToRow(task),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteTask(String id) async {
    final db = await _appDatabase.database;
    await db.delete(AppDatabase.tasksTable, where: 'id = ?', whereArgs: [id]);
  }

  /// Deletes all tasks in [groupId] whose scheduled_date >= [fromDate].
  /// Returns the deleted tasks so callers can cancel notifications or Undo.
  Future<List<TaskItem>> deleteTaskSeriesFromDate(
    String groupId,
    DateTime fromDate,
  ) async {
    final db = await _appDatabase.database;
    final iso = formatDateIso(fromDate);
    late List<TaskItem> removed;
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.tasksTable,
        where: 'recurrence_group_id = ? AND scheduled_date >= ?',
        whereArgs: [groupId, iso],
      );
      removed = rows.map(taskFromRow).toList();
      await txn.delete(
        AppDatabase.tasksTable,
        where: 'recurrence_group_id = ? AND scheduled_date >= ?',
        whereArgs: [groupId, iso],
      );
    });
    return removed;
  }

  /// Atomically replaces all tasks in [groupId] from [fromDate] onward.
  Future<List<TaskItem>> replaceTaskSeriesFromDate({
    required String groupId,
    required DateTime fromDate,
    required List<TaskItem> replacement,
  }) async {
    final db = await _appDatabase.database;
    final iso = formatDateIso(fromDate);
    late List<TaskItem> removed;
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.tasksTable,
        where: 'recurrence_group_id = ? AND scheduled_date >= ?',
        whereArgs: [groupId, iso],
      );
      removed = rows.map(taskFromRow).toList();
      await txn.delete(
        AppDatabase.tasksTable,
        where: 'recurrence_group_id = ? AND scheduled_date >= ?',
        whereArgs: [groupId, iso],
      );
      for (final item in replacement) {
        await txn.insert(
          AppDatabase.tasksTable,
          taskToRow(item),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    return removed;
  }

  static Map<String, Object?> taskToRow(TaskItem task) => <String, Object?>{
        'id': task.id,
        'title': task.title,
        'description': task.description,
        'scheduled_date': task.scheduledDate != null
            ? formatDateIso(task.scheduledDate!)
            : null,
        'start_minutes': task.startMinutes,
        'end_minutes': task.endMinutes,
        'repeat_rule': task.repeatRule.storageKey,
        'repeat_end_date': task.repeatEndDate != null
            ? formatDateIso(task.repeatEndDate!)
            : null,
        'repeat_weekdays': task.repeatWeekdays.isEmpty
            ? null
            : task.repeatWeekdays.join(','),
        'recurrence_group_id': task.recurrenceGroupId,
        'reminder_offset_minutes': task.reminderOffsetMinutes,
        'notification_id': task.notificationId,
        'is_completed': task.isCompleted ? 1 : 0,
        'completed_at': task.completedAt?.toIso8601String(),
        'created_at': task.createdAt.toIso8601String(),
        'updated_at': task.updatedAt.toIso8601String(),
      };

  static TaskItem taskFromRow(Map<String, Object?> row) {
    return TaskItem(
      id: row['id']! as String,
      title: row['title']! as String,
      description: row['description'] as String?,
      scheduledDate: parseDateIso(row['scheduled_date'] as String?),
      startMinutes: row['start_minutes'] as int?,
      endMinutes: row['end_minutes'] as int?,
      repeatRule: RepeatRule.fromStorageKey(row['repeat_rule'] as String?),
      repeatEndDate: parseDateIso(row['repeat_end_date'] as String?),
      repeatWeekdays: _parseWeekdays(row['repeat_weekdays'] as String?),
      recurrenceGroupId: row['recurrence_group_id'] as String?,
      reminderOffsetMinutes: row['reminder_offset_minutes'] as int?,
      notificationId: row['notification_id']! as int,
      isCompleted: (row['is_completed']! as int) == 1,
      completedAt: row['completed_at'] != null
          ? DateTime.parse(row['completed_at']! as String)
          : null,
      createdAt: DateTime.parse(row['created_at']! as String),
      updatedAt: DateTime.parse(row['updated_at']! as String),
    );
  }

  static List<int> _parseWeekdays(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    return raw
        .split(',')
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toList();
  }
}
