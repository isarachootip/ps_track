import 'package:flutter/foundation.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_status.dart';

@immutable
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    this.description,
    this.scheduledDate,
    this.startMinutes,
    this.endMinutes,
    this.repeatRule = RepeatRule.none,
    this.repeatEndDate,
    this.repeatWeekdays = const [],
    this.recurrenceGroupId,
    this.personalTemplateId,
    this.reminderOffsetMinutes,
    required this.notificationId,
    TaskStatus? status,
    bool isCompleted = false,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  })  : status = status ?? (isCompleted ? TaskStatus.completed : TaskStatus.open),
        isCompleted = status != null
            ? status == TaskStatus.completed
            : isCompleted;

  final String id;
  final String title;
  final String? description;
  final DateTime? scheduledDate;
  final int? startMinutes;
  final int? endMinutes;
  final RepeatRule repeatRule;
  final DateTime? repeatEndDate;

  /// ISO weekdays (1=Mon .. 7=Sun) used when repeatRule == weeklyDays.
  final List<int> repeatWeekdays;

  final String? recurrenceGroupId;
  final String? personalTemplateId;
  final int? reminderOffsetMinutes;
  final int notificationId;
  final TaskStatus status;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isClosed => status.isClosed;
  bool get hasTimeBlock => startMinutes != null && endMinutes != null;
  bool get isPartOfSeries =>
      recurrenceGroupId != null && recurrenceGroupId!.isNotEmpty;

  bool get hasReminder =>
      reminderOffsetMinutes != null &&
      scheduledDate != null &&
      startMinutes != null &&
      !isClosed;

  DateTime? get scheduledStartDateTime {
    final date = scheduledDate;
    final start = startMinutes;
    if (date == null || start == null) return null;
    return DateTime(date.year, date.month, date.day, start ~/ 60, start % 60);
  }

  DateTime? get reminderDateTime {
    final startDt = scheduledStartDateTime;
    final offset = reminderOffsetMinutes;
    if (startDt == null || offset == null) return null;
    return startDt.subtract(Duration(minutes: offset));
  }

  bool isOverdue(DateTime now) {
    if (isClosed || scheduledDate == null) return false;
    final startDt = scheduledStartDateTime;
    if (startDt != null) return startDt.isBefore(now);
    final today = DateTime(now.year, now.month, now.day);
    final dueDay =
        DateTime(scheduledDate!.year, scheduledDate!.month, scheduledDate!.day);
    return dueDay.isBefore(today);
  }

  String? validate() {
    if (title.trim().isEmpty) return 'กรุณากรอกชื่องาน';
    if (startMinutes != null && (startMinutes! < 0 || startMinutes! > 1439)) {
      return 'เวลาเริ่มต้นไม่ถูกต้อง';
    }
    if (endMinutes != null) {
      if (startMinutes == null) return 'กรุณาระบุเวลาเริ่มต้นก่อนกำหนดเวลาสิ้นสุด';
      if (endMinutes! <= startMinutes! || endMinutes! > 1440) {
        return 'เวลาสิ้นสุดต้องมากกว่าเวลาเริ่มต้น';
      }
    }
    if (repeatRule != RepeatRule.none && scheduledDate == null) {
      return 'กรุณาระบุวันเริ่มต้นสำหรับงานทำซ้ำ';
    }
    if (repeatRule.requiresEndDate) {
      if (repeatEndDate == null) return 'กรุณาระบุวันสิ้นสุดการทำซ้ำ';
      final start = DateTime(
        scheduledDate!.year,
        scheduledDate!.month,
        scheduledDate!.day,
      );
      final end = DateTime(
        repeatEndDate!.year,
        repeatEndDate!.month,
        repeatEndDate!.day,
      );
      if (end.isBefore(start)) return 'วันสิ้นสุดการทำซ้ำต้องไม่ก่อนวันเริ่มต้น';
    }
    if (repeatRule == RepeatRule.weeklyDays && repeatWeekdays.isEmpty) {
      return 'กรุณาเลือกอย่างน้อย 1 วันในสัปดาห์';
    }
    if (reminderOffsetMinutes != null &&
        (scheduledDate == null || startMinutes == null)) {
      return 'กรุณาระบุวันและเวลาเพื่อเปิดการแจ้งเตือน';
    }
    return null;
  }

  TaskItem copyWith({
    String? id,
    String? title,
    String? description,
    bool clearDescription = false,
    DateTime? scheduledDate,
    bool clearScheduledDate = false,
    int? startMinutes,
    bool clearStartMinutes = false,
    int? endMinutes,
    bool clearEndMinutes = false,
    RepeatRule? repeatRule,
    DateTime? repeatEndDate,
    bool clearRepeatEndDate = false,
    List<int>? repeatWeekdays,
    String? recurrenceGroupId,
    bool clearRecurrenceGroupId = false,
    String? personalTemplateId,
    bool clearPersonalTemplateId = false,
    int? reminderOffsetMinutes,
    bool clearReminderOffset = false,
    int? notificationId,
    TaskStatus? status,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    final resolvedStatus = status ??
        (isCompleted != null
            ? (isCompleted ? TaskStatus.completed : TaskStatus.open)
            : this.status);
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      scheduledDate:
          clearScheduledDate ? null : (scheduledDate ?? this.scheduledDate),
      startMinutes:
          clearStartMinutes ? null : (startMinutes ?? this.startMinutes),
      endMinutes: clearEndMinutes ? null : (endMinutes ?? this.endMinutes),
      repeatRule: repeatRule ?? this.repeatRule,
      repeatEndDate:
          clearRepeatEndDate ? null : (repeatEndDate ?? this.repeatEndDate),
      repeatWeekdays: repeatWeekdays ?? this.repeatWeekdays,
      recurrenceGroupId: clearRecurrenceGroupId
          ? null
          : (recurrenceGroupId ?? this.recurrenceGroupId),
      personalTemplateId: clearPersonalTemplateId
          ? null
          : (personalTemplateId ?? this.personalTemplateId),
      reminderOffsetMinutes: clearReminderOffset
          ? null
          : (reminderOffsetMinutes ?? this.reminderOffsetMinutes),
      notificationId: notificationId ?? this.notificationId,
      status: resolvedStatus,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskItem &&
          other.id == id &&
          other.title == title &&
          other.description == description &&
          other.scheduledDate == scheduledDate &&
          other.startMinutes == startMinutes &&
          other.endMinutes == endMinutes &&
          other.repeatRule == repeatRule &&
          other.repeatEndDate == repeatEndDate &&
          listEquals(other.repeatWeekdays, repeatWeekdays) &&
          other.recurrenceGroupId == recurrenceGroupId &&
          other.personalTemplateId == personalTemplateId &&
          other.reminderOffsetMinutes == reminderOffsetMinutes &&
          other.notificationId == notificationId &&
          other.status == status &&
          other.isCompleted == isCompleted &&
          other.completedAt == completedAt &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt &&
          other.deletedAt == deletedAt);

  @override
  int get hashCode => Object.hash(
        id,
        title,
        description,
        scheduledDate,
        startMinutes,
        endMinutes,
        repeatRule,
        repeatEndDate,
        Object.hashAll(repeatWeekdays),
        recurrenceGroupId,
        personalTemplateId,
        reminderOffsetMinutes,
        notificationId,
        status,
        completedAt,
        createdAt,
        updatedAt,
        deletedAt,
      );
}
