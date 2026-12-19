import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/domain/models/task_status.dart';
import 'package:sqflite/sqflite.dart';

class TaskRepository {
  TaskRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<TaskItem>> getAllTasks({bool includeDeleted = false}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tasksTable,
      where: includeDeleted ? null : 'deleted_at IS NULL',
    );
    return rows.map(taskFromRow).toList();
  }

  Future<List<TaskItem>> getModifiedSince(DateTime? since) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tasksTable,
      where: since != null ? 'updated_at > ?' : null,
      whereArgs: since != null ? [since.toIso8601String()] : null,
    );
    return rows.map(taskFromRow).toList();
  }

  Future<TaskItem?> getTaskById(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tasksTable,
      where: 'id = ? AND deleted_at IS NULL',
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

  Future<void> deleteTask(String id, {DateTime? now}) async {
    final db = await _appDatabase.database;
    final ts = (now ?? DateTime.now()).toIso8601String();
    await db.update(
      AppDatabase.tasksTable,
      {'deleted_at': ts, 'updated_at': ts},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllTasks() async {
    final db = await _appDatabase.database;
    await db.delete(AppDatabase.tasksTable);
  }

  Future<List<TaskItem>> deleteTaskSeriesFromDate(
    String groupId,
    DateTime fromDate, {
    DateTime? now,
  }) async {
    final db = await _appDatabase.database;
    final iso = formatDateIso(fromDate);
    final ts = (now ?? DateTime.now()).toIso8601String();
    late List<TaskItem> removed;
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.tasksTable,
        where:
            'recurrence_group_id = ? AND scheduled_date >= ? AND deleted_at IS NULL',
        whereArgs: [groupId, iso],
      );
      removed = rows.map(taskFromRow).toList();
      await txn.update(
        AppDatabase.tasksTable,
        {'deleted_at': ts, 'updated_at': ts},
        where: 'recurrence_group_id = ? AND scheduled_date >= ?',
        whereArgs: [groupId, iso],
      );
    });
    return removed;
  }

  Future<List<TaskItem>> replaceTaskSeriesFromDate({
    required String groupId,
    required DateTime fromDate,
    required List<TaskItem> replacement,
    DateTime? now,
  }) async {
    final db = await _appDatabase.database;
    final iso = formatDateIso(fromDate);
    final ts = (now ?? DateTime.now()).toIso8601String();
    late List<TaskItem> removed;
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.tasksTable,
        where:
            'recurrence_group_id = ? AND scheduled_date >= ? AND deleted_at IS NULL',
        whereArgs: [groupId, iso],
      );
      removed = rows.map(taskFromRow).toList();
      await txn.update(
        AppDatabase.tasksTable,
        {'deleted_at': ts, 'updated_at': ts},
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
        'personal_template_id': task.personalTemplateId,
        'reminder_offset_minutes': task.reminderOffsetMinutes,
        'notification_id': task.notificationId,
        'status': task.status.storageKey,
        'is_completed': task.isCompleted ? 1 : 0,
        'completed_at': task.completedAt?.toIso8601String(),
        'created_at': task.createdAt.toIso8601String(),
        'updated_at': task.updatedAt.toIso8601String(),
        'deleted_at': task.deletedAt?.toIso8601String(),
      };

  static TaskItem taskFromRow(Map<String, Object?> row) {
    final legacyCompleted = (row['is_completed']! as int) == 1;
    final status = TaskStatus.fromStorageKey(
      row['status'] as String?,
      legacyIsCompleted: legacyCompleted,
    );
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
      personalTemplateId: row['personal_template_id'] as String?,
      reminderOffsetMinutes: row['reminder_offset_minutes'] as int?,
      notificationId: row['notification_id']! as int,
      status: status,
      completedAt: row['completed_at'] != null
          ? DateTime.parse(row['completed_at']! as String)
          : null,
      createdAt: DateTime.parse(row['created_at']! as String),
      updatedAt: DateTime.parse(row['updated_at']! as String),
      deletedAt: row['deleted_at'] != null
          ? DateTime.parse(row['deleted_at']! as String)
          : null,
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
