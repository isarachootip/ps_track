import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class TasksNotifier extends AsyncNotifier<List<TaskItem>> {
  static const _uuid = Uuid();

  TaskRepository get _repo => ref.read(taskRepositoryProvider);
  NotificationScheduler get _notifications =>
      ref.read(notificationSchedulerProvider);

  @override
  Future<List<TaskItem>> build() => _repo.getAllTasks();

  Future<bool> saveTask({
    TaskItem? existing,
    required String title,
    String? description,
    DateTime? scheduledDate,
    int? startMinutes,
    int? endMinutes,
    RepeatRule repeatRule = RepeatRule.none,
    int? reminderOffsetMinutes,
  }) async {
    final now = DateTime.now();
    final id = existing?.id ?? _uuid.v4();
    final notificationId = existing?.notificationId ?? _notificationIdFor(id);

    final task = TaskItem(
      id: id,
      title: title.trim(),
      description:
          (description?.trim().isEmpty ?? true) ? null : description!.trim(),
      scheduledDate:
          scheduledDate != null ? normalizeDate(scheduledDate) : null,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      repeatRule: repeatRule,
      reminderOffsetMinutes: reminderOffsetMinutes,
      notificationId: notificationId,
      isCompleted: existing?.isCompleted ?? false,
      completedAt: existing?.completedAt,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    final validationError = task.validate();
    if (validationError != null) {
      throw ArgumentError(validationError);
    }

    var permissionGranted = true;
    if (task.hasReminder) {
      permissionGranted = await _notifications.requestPermissions();
    }

    await _repo.upsertTask(task);
    if (task.hasReminder && permissionGranted) {
      await _notifications.scheduleForTask(task);
    } else {
      await _notifications.cancelForTask(task.notificationId);
    }

    await _reload();
    return permissionGranted;
  }

  Future<void> toggleComplete(TaskItem task) async {
    final now = DateTime.now();
    if (!task.isCompleted && task.repeatRule != RepeatRule.none) {
      final nextDate = calculateNextOccurrenceDate(task);
      if (nextDate != null) {
        final completedId = _uuid.v4();
        final completedRecord = task.copyWith(
          id: completedId,
          repeatRule: RepeatRule.none,
          clearReminderOffset: true,
          notificationId: _notificationIdFor(completedId),
          isCompleted: true,
          completedAt: now,
          updatedAt: now,
        );
        final nextOccurrence = task.copyWith(
          scheduledDate: nextDate,
          isCompleted: false,
          clearCompletedAt: true,
          updatedAt: now,
        );
        await _repo.completeRecurringTask(
          current: task,
          completedRecord: completedRecord,
          nextOccurrence: nextOccurrence,
        );
        await _notifications.scheduleForTask(nextOccurrence);
        await _reload();
        return;
      }
    }

    final updated = task.copyWith(
      isCompleted: !task.isCompleted,
      completedAt: !task.isCompleted ? now : null,
      clearCompletedAt: task.isCompleted,
      updatedAt: now,
    );
    await _repo.upsertTask(updated);
    if (updated.isCompleted) {
      await _notifications.cancelForTask(updated.notificationId);
    } else if (updated.hasReminder) {
      await _notifications.scheduleForTask(updated);
    }
    await _reload();
  }

  Future<void> markDoneById(String taskId) async {
    final task = await _repo.getTaskById(taskId);
    if (task != null && !task.isCompleted) {
      await toggleComplete(task);
    }
  }

  Future<void> snoozeById(String taskId, Duration delay) async {
    final task = await _repo.getTaskById(taskId);
    if (task != null && !task.isCompleted) {
      await _notifications.scheduleSnooze(task, delay);
    }
  }

  Future<void> deleteTask(TaskItem task) async {
    final current = state.asData?.value ?? const <TaskItem>[];
    state = AsyncData(current.where((t) => t.id != task.id).toList());
    await _repo.deleteTask(task.id);
    await _notifications.cancelForTask(task.notificationId);
  }

  Future<void> restoreTask(TaskItem task) async {
    await _repo.upsertTask(task);
    if (task.hasReminder) {
      await _notifications.scheduleForTask(task);
    }
    await _reload();
  }

  Future<void> _reload() async {
    state = AsyncData(await _repo.getAllTasks());
  }

  static int _notificationIdFor(String id) => id.hashCode & 0x7fffffff;
}

final tasksProvider =
    AsyncNotifierProvider<TasksNotifier, List<TaskItem>>(TasksNotifier.new);
