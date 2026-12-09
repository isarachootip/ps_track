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
    notificationId: id.hashCode & 0x7fffffff,
    isCompleted: isCompleted,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('calculateNextOccurrenceDate', () {
    test('returns null for non-repeating task', () {
      final task = _makeTask(id: '1', scheduledDate: DateTime(2026, 12, 9));
      expect(calculateNextOccurrenceDate(task), isNull);
    });

    test('advances daily and weekly properly', () {
      final daily = _makeTask(
        id: '1',
        scheduledDate: DateTime(2026, 12, 31),
        repeatRule: RepeatRule.daily,
      );
      expect(calculateNextOccurrenceDate(daily), DateTime(2027, 1, 1));

      final weekly = _makeTask(
        id: '2',
        scheduledDate: DateTime(2026, 12, 9),
        repeatRule: RepeatRule.weekly,
      );
      expect(calculateNextOccurrenceDate(weekly), DateTime(2026, 12, 16));
    });

    test('clamps monthly end-of-month dates (Jan 31 -> Feb 28)', () {
      final monthly = _makeTask(
        id: '3',
        scheduledDate: DateTime(2026, 1, 31),
        repeatRule: RepeatRule.monthly,
      );
      expect(calculateNextOccurrenceDate(monthly), DateTime(2026, 2, 28));
    });
  });

  group('findOverlappingTaskIds', () {
    test('detects overlapping time blocks and ignores touching/completed ones', () {
      final tasks = [
        _makeTask(id: 'a', startMinutes: 540, endMinutes: 630), // 09:00-10:30
        _makeTask(id: 'b', startMinutes: 600, endMinutes: 660), // 10:00-11:00
        _makeTask(id: 'c', startMinutes: 660, endMinutes: 720), // 11:00-12:00
        _makeTask(
          id: 'd',
          startMinutes: 550,
          endMinutes: 620,
          isCompleted: true,
        ),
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
        _makeTask(
          id: 'done',
          scheduledDate: DateTime(2026, 12, 9),
          isCompleted: true,
        ),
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
    test('rejects invalid title, end <= start, and reminder without time', () {
      expect(_makeTask(id: '1', title: '   ').validate(), isNotNull);
      expect(
        _makeTask(id: '2', startMinutes: 600, endMinutes: 600).validate(),
        isNotNull,
      );
      final badReminder = _makeTask(id: '3').copyWith(reminderOffsetMinutes: 15);
      expect(badReminder.validate(), isNotNull);
    });
  });
}
