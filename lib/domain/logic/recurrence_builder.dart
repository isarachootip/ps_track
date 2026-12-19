import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:uuid/uuid.dart';

class RecurrenceBuilder {
  const RecurrenceBuilder._();

  static const _uuid = Uuid();

  static int notificationIdFor(String id) => id.hashCode & 0x7fffffff;

  static List<TaskItem> buildSeries({
    required String groupId,
    required String title,
    String? description,
    required DateTime startDate,
    DateTime? endDate,
    int? startMinutes,
    int? endMinutes,
    required RepeatRule repeatRule,
    List<int> repeatWeekdays = const [],
    List<DateTime> customDates = const [],
    String? personalTemplateId,
    int? reminderOffsetMinutes,
    required DateTime now,
  }) {
    final normEnd = endDate != null ? normalizeDate(endDate) : null;
    final cleanWeekdays = repeatWeekdays.where((d) => d >= 1 && d <= 7).toSet().toList()
      ..sort();
    final dates = generateRecurringDates(
      startDate: startDate,
      endDate: normEnd,
      repeatRule: repeatRule,
      weekdays: cleanWeekdays,
      customDates: customDates,
    );

    final effectiveEnd =
        repeatRule == RepeatRule.customDates && dates.isNotEmpty
            ? dates.last
            : normEnd;

    return [
      for (final day in dates)
        buildSingle(
          id: _uuid.v4(),
          title: title,
          description: description,
          scheduledDate: day,
          startMinutes: startMinutes,
          endMinutes: endMinutes,
          repeatRule: repeatRule,
          repeatEndDate: effectiveEnd,
          repeatWeekdays: cleanWeekdays,
          recurrenceGroupId: groupId,
          personalTemplateId: personalTemplateId,
          reminderOffsetMinutes: reminderOffsetMinutes,
          now: now,
        ),
    ];
  }

  static TaskItem buildSingle({
    required String id,
    int? notificationId,
    required String title,
    String? description,
    DateTime? scheduledDate,
    int? startMinutes,
    int? endMinutes,
    required RepeatRule repeatRule,
    DateTime? repeatEndDate,
    List<int> repeatWeekdays = const [],
    String? recurrenceGroupId,
    String? personalTemplateId,
    int? reminderOffsetMinutes,
    bool isCompleted = false,
    DateTime? completedAt,
    DateTime? createdAt,
    required DateTime now,
  }) {
    return TaskItem(
      id: id,
      title: title,
      description: description,
      scheduledDate: scheduledDate,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      repeatRule: repeatRule,
      repeatEndDate: repeatEndDate,
      repeatWeekdays: repeatWeekdays,
      recurrenceGroupId: recurrenceGroupId,
      personalTemplateId: personalTemplateId,
      reminderOffsetMinutes: reminderOffsetMinutes,
      notificationId: notificationId ?? notificationIdFor(id),
      isCompleted: isCompleted,
      completedAt: completedAt,
      createdAt: createdAt ?? now,
      updatedAt: now,
    );
  }
}
