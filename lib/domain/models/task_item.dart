import 'package:flutter/foundation.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';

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
    this.reminderOffsetMinutes,
    required this.notificationId,
    this.isCompleted = false,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String? description;

  /// Local calendar date normalized to year-month-day (00:00:00).
  final DateTime? scheduledDate;

  /// Minutes from midnight (0..1439).
  final int? startMinutes;

  /// Minutes from midnight (1..1440), must be > startMinutes if present.
  final int? endMinutes;

  final RepeatRule repeatRule;

  /// Null means no reminder; 0 = exact time; 15 = 15m before; 60 = 1h before.
  final int? reminderOffsetMinutes;

  final int notificationId;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasTimeBlock => startMinutes != null && endMinutes != null;

  bool get hasReminder =>
      reminderOffsetMinutes != null &&
      scheduledDate != null &&
      startMinutes != null &&
      !isCompleted;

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
    if (isCompleted || scheduledDate == null) return false;
    final startDt = scheduledStartDateTime;
    if (startDt != null) {
      return startDt.isBefore(now);
    }
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(
      scheduledDate!.year,
      scheduledDate!.month,
      scheduledDate!.day,
    );
    return dueDay.isBefore(today);
  }

  String? validate() {
    if (title.trim().isEmpty) {
      return 'กรุณากรอกชื่องาน';
    }
    if (startMinutes != null && (startMinutes! < 0 || startMinutes! > 1439)) {
      return 'เวลาเริ่มต้นไม่ถูกต้อง';
    }
    if (endMinutes != null) {
      if (startMinutes == null) {
        return 'กรุณาระบุเวลาเริ่มต้นก่อนกำหนดเวลาสิ้นสุด';
      }
      if (endMinutes! <= startMinutes! || endMinutes! > 1440) {
        return 'เวลาสิ้นสุดต้องมากกว่าเวลาเริ่มต้น';
      }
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
    int? reminderOffsetMinutes,
    bool clearReminderOffset = false,
    int? notificationId,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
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
      reminderOffsetMinutes: clearReminderOffset
          ? null
          : (reminderOffsetMinutes ?? this.reminderOffsetMinutes),
      notificationId: notificationId ?? this.notificationId,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskItem &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.scheduledDate == scheduledDate &&
        other.startMinutes == startMinutes &&
        other.endMinutes == endMinutes &&
        other.repeatRule == repeatRule &&
        other.reminderOffsetMinutes == reminderOffsetMinutes &&
        other.notificationId == notificationId &&
        other.isCompleted == isCompleted &&
        other.completedAt == completedAt &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        description,
        scheduledDate,
        startMinutes,
        endMinutes,
        repeatRule,
        reminderOffsetMinutes,
        notificationId,
        isCompleted,
        completedAt,
        createdAt,
        updatedAt,
      );
}
