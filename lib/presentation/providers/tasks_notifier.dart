import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/domain/logic/recurrence_builder.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/domain/models/task_status.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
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
    RecurrenceEditScope editScope = RecurrenceEditScope.singleOnly,
    required String title,
    String? description,
    DateTime? scheduledDate,
    int? startMinutes,
    int? endMinutes,
    RepeatRule repeatRule = RepeatRule.none,
    DateTime? repeatEndDate,
    List<int> repeatWeekdays = const [],
    List<DateTime> customDates = const [],
    String? personalTemplateId,
    int? reminderOffsetMinutes,
  }) async {
    final now = DateTime.now();
    final cleanDesc =
        (description?.trim().isEmpty ?? true) ? null : description!.trim();
    final normStart =
        scheduledDate != null ? normalizeDate(scheduledDate) : null;
    final normEnd = repeatEndDate != null ? normalizeDate(repeatEndDate) : null;

    final hasCustomSeries =
        repeatRule == RepeatRule.customDates && customDates.isNotEmpty;
    final hasRangeSeries =
        repeatRule.requiresEndDate && normStart != null && normEnd != null;
    final needsSeries = (hasCustomSeries || hasRangeSeries) &&
        (existing == null ||
            editScope == RecurrenceEditScope.thisAndFollowing ||
            !existing.isPartOfSeries);

    final permissionGranted = reminderOffsetMinutes != null
        ? await _notifications.requestPermissions()
        : true;

    if (needsSeries) {
      final groupId = existing?.recurrenceGroupId ?? _uuid.v4();
      final effectiveStart =
          normStart ?? (customDates.isNotEmpty ? normalizeDate(customDates.first) : normalizeDate(now));
      final items = RecurrenceBuilder.buildSeries(
        groupId: groupId,
        title: title.trim(),
        description: cleanDesc,
        startDate: effectiveStart,
        endDate: normEnd,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
        repeatRule: repeatRule,
        repeatWeekdays: repeatWeekdays,
        customDates: customDates,
        personalTemplateId: personalTemplateId,
        reminderOffsetMinutes: reminderOffsetMinutes,
        now: now,
      );
      if (items.isEmpty) {
        throw ArgumentError('ไม่พบวันที่ตรงกับเงื่อนไขการทำซ้ำที่เลือก');
      }
      for (final item in items) {
        final err = item.validate();
        if (err != null) throw ArgumentError(err);
      }

      if (existing != null &&
          existing.isPartOfSeries &&
          existing.scheduledDate != null &&
          editScope == RecurrenceEditScope.thisAndFollowing) {
        await _repo.replaceTaskSeriesFromDate(
          groupId: existing.recurrenceGroupId!,
          fromDate: existing.scheduledDate!,
          replacement: items,
        );
      } else {
        if (existing != null) await _repo.deleteTask(existing.id);
        await _repo.upsertTasksBatch(items);
      }
      await _reloadAndReschedule(permissionGranted: permissionGranted);
      return permissionGranted;
    }

    final detachFromSeries = existing?.isPartOfSeries == true;
    final singleTask = RecurrenceBuilder.buildSingle(
      id: existing?.id ?? _uuid.v4(),
      notificationId: existing?.notificationId,
      title: title.trim(),
      description: cleanDesc,
      scheduledDate: normStart,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      repeatRule: detachFromSeries ? RepeatRule.none : repeatRule,
      repeatEndDate: detachFromSeries ? null : normEnd,
      recurrenceGroupId: detachFromSeries ? null : existing?.recurrenceGroupId,
      personalTemplateId: personalTemplateId,
      reminderOffsetMinutes: reminderOffsetMinutes,
      isCompleted: existing?.isCompleted ?? false,
      completedAt: existing?.completedAt,
      createdAt: existing?.createdAt,
      now: now,
    );

    final validationError = singleTask.validate();
    if (validationError != null) throw ArgumentError(validationError);

    if (existing != null &&
        existing.isPartOfSeries &&
        existing.scheduledDate != null &&
        editScope == RecurrenceEditScope.thisAndFollowing) {
      await _repo.replaceTaskSeriesFromDate(
        groupId: existing.recurrenceGroupId!,
        fromDate: existing.scheduledDate!,
        replacement: [singleTask],
      );
      await _reloadAndReschedule(permissionGranted: permissionGranted);
      return permissionGranted;
    }

    await _repo.upsertTask(singleTask);
    if (singleTask.hasReminder && permissionGranted) {
      await _notifications.scheduleForTask(singleTask);
    } else {
      await _notifications.cancelForTask(singleTask.notificationId);
    }
    await _reload();
    return permissionGranted;
  }

  Future<void> toggleComplete(TaskItem task) async {
    final nextStatus =
        task.isClosed ? TaskStatus.open : TaskStatus.completed;
    await setStatus(task, nextStatus);
  }

  Future<void> setStatus(TaskItem task, TaskStatus nextStatus) async {
    final now = DateTime.now();
    final updated = task.copyWith(
      status: nextStatus,
      completedAt: nextStatus == TaskStatus.completed ? now : null,
      clearCompletedAt: nextStatus != TaskStatus.completed,
      updatedAt: now,
    );
    await _repo.upsertTask(updated);
    if (updated.isClosed) {
      await _notifications.cancelForTask(updated.notificationId);
    } else if (updated.hasReminder) {
      await _notifications.scheduleForTask(updated);
    }
    await _reload();
  }

  Future<void> markDoneById(String taskId) async {
    final task = await _repo.getTaskById(taskId);
    if (task != null && !task.isCompleted) await toggleComplete(task);
  }

  Future<void> snoozeById(String taskId, Duration delay) async {
    final task = await _repo.getTaskById(taskId);
    if (task != null && !task.isCompleted) {
      await _notifications.scheduleSnooze(task, delay);
    }
  }

  Future<List<TaskItem>> deleteTask(
    TaskItem task, {
    RecurrenceEditScope scope = RecurrenceEditScope.singleOnly,
  }) async {
    if (scope == RecurrenceEditScope.thisAndFollowing &&
        task.isPartOfSeries &&
        task.scheduledDate != null) {
      final removed = await _repo.deleteTaskSeriesFromDate(
        task.recurrenceGroupId!,
        task.scheduledDate!,
      );
      await _reloadAndReschedule(permissionGranted: true);
      return removed;
    }

    final current = state.asData?.value ?? const <TaskItem>[];
    state = AsyncData(current.where((t) => t.id != task.id).toList());
    await _repo.deleteTask(task.id);
    await _notifications.cancelForTask(task.notificationId);
    _triggerSync();
    return [task];
  }

  Future<void> restoreTasks(List<TaskItem> tasks) async {
    if (tasks.isEmpty) return;
    final now = DateTime.now();
    final restored = tasks
        .map((t) => t.copyWith(clearDeletedAt: true, updatedAt: now))
        .toList();
    await _repo.upsertTasksBatch(restored);
    await _reloadAndReschedule(permissionGranted: true);
  }

  Future<void> _reload() async {
    state = AsyncData(await _repo.getAllTasks());
    _triggerSync();
  }

  Future<void> _reloadAndReschedule({required bool permissionGranted}) async {
    final all = await _repo.getAllTasks();
    state = AsyncData(all);
    if (permissionGranted) await _notifications.rescheduleAll(all);
    _triggerSync();
  }

  void _triggerSync() {
    Future.microtask(() => ref.read(syncProvider.notifier).syncNow(silent: true));
  }
}

final tasksProvider =
    AsyncNotifierProvider<TasksNotifier, List<TaskItem>>(TasksNotifier.new);
