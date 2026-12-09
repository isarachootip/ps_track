import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';

DateTime normalizeDate(DateTime date) =>
    DateTime(date.year, date.month, date.day);

bool isSameDayDate(DateTime? a, DateTime? b) {
  if (a == null || b == null) return false;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Calculates the next occurrence date from [base] for [repeatRule].
/// Preserves [anchorDay] for monthly clamping (e.g. Jan 31 -> Feb 28 -> Mar 31).
DateTime? calculateNextDate(
  DateTime base,
  RepeatRule repeatRule, {
  int? anchorDay,
}) {
  switch (repeatRule) {
    case RepeatRule.none:
      return null;
    case RepeatRule.daily:
      return DateTime(base.year, base.month, base.day + 1);
    case RepeatRule.weekly:
      return DateTime(base.year, base.month, base.day + 7);
    case RepeatRule.monthly:
      final targetMonthIndex = (base.month - 1) + 1;
      final targetYear = base.year + (targetMonthIndex ~/ 12);
      final targetMonth = (targetMonthIndex % 12) + 1;
      final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
      final desiredDay = anchorDay ?? base.day;
      final clamped = desiredDay > lastDay ? lastDay : desiredDay;
      return DateTime(targetYear, targetMonth, clamped);
  }
}

DateTime? calculateNextOccurrenceDate(TaskItem task) {
  final base = task.scheduledDate;
  if (base == null || task.repeatRule == RepeatRule.none) return null;
  return calculateNextDate(base, task.repeatRule);
}

/// Generates all occurrence dates from [startDate] through [endDate] inclusive,
/// capped at [maxCount] (default 365) for safety.
List<DateTime> generateRecurringDates({
  required DateTime startDate,
  required DateTime endDate,
  required RepeatRule repeatRule,
  int maxCount = 365,
}) {
  final start = normalizeDate(startDate);
  final end = normalizeDate(endDate);
  if (end.isBefore(start)) return const [];
  if (repeatRule == RepeatRule.none) return [start];

  final dates = <DateTime>[start];
  final anchorDay = start.day;
  var current = start;

  while (dates.length < maxCount) {
    final next = calculateNextDate(current, repeatRule, anchorDay: anchorDay);
    if (next == null || next.isAfter(end)) break;
    dates.add(next);
    current = next;
  }
  return dates;
}

Set<String> findOverlappingTaskIds(List<TaskItem> dayTasks) {
  final timed = dayTasks
      .where((t) => !t.isCompleted && t.hasTimeBlock)
      .toList()
    ..sort((a, b) => a.startMinutes!.compareTo(b.startMinutes!));

  final overlapping = <String>{};
  for (var i = 0; i < timed.length; i++) {
    final current = timed[i];
    for (var j = i + 1; j < timed.length; j++) {
      final candidate = timed[j];
      if (candidate.startMinutes! < current.endMinutes!) {
        overlapping.add(current.id);
        overlapping.add(candidate.id);
      } else {
        break;
      }
    }
  }
  return overlapping;
}

List<TaskItem> filterActiveTasks(
  List<TaskItem> tasks,
  TaskFilter filter,
  DateTime now,
) {
  final today = normalizeDate(now);
  final active = tasks.where((t) => !t.isCompleted);

  final filtered = switch (filter) {
    TaskFilter.today => active.where((t) {
        if (t.scheduledDate == null) return false;
        return !normalizeDate(t.scheduledDate!).isAfter(today);
      }),
    TaskFilter.upcoming => active.where((t) {
        if (t.scheduledDate == null) return false;
        return normalizeDate(t.scheduledDate!).isAfter(today);
      }),
    TaskFilter.all => active,
  };

  final result = filtered.toList();
  result.sort(compareTasksChronologically);
  return result;
}

int compareTasksChronologically(TaskItem a, TaskItem b) {
  final aDate = a.scheduledDate;
  final bDate = b.scheduledDate;
  if (aDate != null && bDate != null) {
    final dateCmp = normalizeDate(aDate).compareTo(normalizeDate(bDate));
    if (dateCmp != 0) return dateCmp;
  } else if (aDate != null) {
    return -1;
  } else if (bDate != null) {
    return 1;
  }

  final aStart = a.startMinutes;
  final bStart = b.startMinutes;
  if (aStart != null && bStart != null) {
    final startCmp = aStart.compareTo(bStart);
    if (startCmp != 0) return startCmp;
  } else if (aStart != null) {
    return -1;
  } else if (bStart != null) {
    return 1;
  }

  return a.createdAt.compareTo(b.createdAt);
}

String formatMinutesOfDay(int minutes) {
  final h = (minutes ~/ 60).toString().padLeft(2, '0');
  final m = (minutes % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

String formatDateIso(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? parseDateIso(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = raw.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}
