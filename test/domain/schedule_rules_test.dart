import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';

TaskItem _makeTask({
  required String id,
  String title = 'Task',
  DateTime? scheduledDate,
  int? startMinutes,
  int? endMinutes,
  RepeatRule repeatRule = RepeatRule.none,
  DateTime? repeatEndDate,
  bool isCompleted = false,
}) {
  final now = DateTime(2026, 12, 9, 9, 0);
  return TaskItem(
    id: id,
    title: title,
    scheduledDate: scheduledDate,
    startMinutes: startMinutes,
    endMinutes: endMinutes,
    repeatRule: repeatRule,
    repeatEndDate: repeatEndDate,
    notificationId: id.hashCode & 0x7fffffff,
    isCompleted: isCompleted,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('generateRecurringDates', () {
    test('generates daily dates inclusively through endDate', () {
      final dates = generateRecurringDates(
        startDate: DateTime(2026, 12, 9),
        endDate: DateTime(2026, 12, 12),
        repeatRule: RepeatRule.daily,
      );
      expect(dates, [
        DateTime(2026, 12, 9),
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 11),
        DateTime(2026, 12, 12),
      ]);
    });

    test('preserves anchor day for monthly clamping (Jan 31 -> Feb 28 -> Mar 31)', () {
      final dates = generateRecurringDates(
        startDate: DateTime(2026, 1, 31),
        endDate: DateTime(2026, 3, 31),
        repeatRule: RepeatRule.monthly,
      );
      expect(dates, [
        DateTime(2026, 1, 31),
        DateTime(2026, 2, 28),
        DateTime(2026, 3, 31),
      ]);
    });

    test('respects maxCount cap', () {
      final dates = generateRecurringDates(
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2030, 1, 1),
        repeatRule: RepeatRule.daily,
        maxCount: 10,
      );
      expect(dates.length, 10);
    });

    test('generates weeklyDays only on selected ISO weekdays (Mon/Wed/Fri)', () {
      // 2026-12-14 is Monday, 2026-12-20 is Sunday
      final dates = generateRecurringDates(
        startDate: DateTime(2026, 12, 14),
        endDate: DateTime(2026, 12, 20),
        repeatRule: RepeatRule.weeklyDays,
        weekdays: const [1, 3, 5],
      );
      expect(dates, [
        DateTime(2026, 12, 14), // Mon
        DateTime(2026, 12, 16), // Wed
        DateTime(2026, 12, 18), // Fri
      ]);
    });

    test('deduplicates and sorts customDates', () {
      final dates = generateRecurringDates(
        startDate: DateTime(2026, 12, 10),
        repeatRule: RepeatRule.customDates,
        customDates: [
          DateTime(2026, 12, 20),
          DateTime(2026, 12, 12),
          DateTime(2026, 12, 12, 15, 30),
        ],
      );
      expect(dates, [DateTime(2026, 12, 12), DateTime(2026, 12, 20)]);
    });
  });

  group('findOverlappingTaskIds', () {
    test('detects overlapping time blocks and ignores touching/completed ones', () {
      final tasks = [
        _makeTask(id: 'a', startMinutes: 540, endMinutes: 630),
        _makeTask(id: 'b', startMinutes: 600, endMinutes: 660),
        _makeTask(id: 'c', startMinutes: 660, endMinutes: 720),
        _makeTask(id: 'd', startMinutes: 550, endMinutes: 620, isCompleted: true),
      ];
      expect(findOverlappingTaskIds(tasks), {'a', 'b'});
    });
  });

  group('filterActiveTasks', () {
    test('separates today (with overdue), upcoming, and all', () {
      final now = DateTime(2026, 12, 9, 10, 0);
      final tasks = [
        _makeTask(id: 'overdue', scheduledDate: DateTime(2026, 12, 8)),
        _makeTask(id: 'today', scheduledDate: DateTime(2026, 12, 9)),
        _makeTask(id: 'upcoming', scheduledDate: DateTime(2026, 12, 12)),
        _makeTask(id: 'unscheduled'),
        _makeTask(id: 'done', scheduledDate: DateTime(2026, 12, 9), isCompleted: true),
      ];

      expect(
        filterActiveTasks(tasks, TaskFilter.today, now).map((t) => t.id),
        ['overdue', 'today'],
      );
      expect(
        filterActiveTasks(tasks, TaskFilter.upcoming, now).map((t) => t.id),
        ['upcoming'],
      );
      expect(
        filterActiveTasks(tasks, TaskFilter.all, now).map((t) => t.id),
        ['overdue', 'today', 'upcoming', 'unscheduled'],
      );
    });
  });

  group('TaskItem.validate', () {
    test('rejects missing repeatEndDate or endDate before startDate', () {
      expect(
        _makeTask(
          id: '1',
          scheduledDate: DateTime(2026, 12, 9),
          repeatRule: RepeatRule.daily,
        ).validate(),
        isNotNull,
      );
      expect(
        _makeTask(
          id: '2',
          scheduledDate: DateTime(2026, 12, 10),
          repeatRule: RepeatRule.daily,
          repeatEndDate: DateTime(2026, 12, 9),
        ).validate(),
        isNotNull,
      );
      expect(
        _makeTask(
          id: '3',
          scheduledDate: DateTime(2026, 12, 9),
          repeatRule: RepeatRule.daily,
          repeatEndDate: DateTime(2026, 12, 15),
        ).validate(),
        isNull,
      );
    });
  });
}
