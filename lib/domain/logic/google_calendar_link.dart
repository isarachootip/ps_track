import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';

class GoogleCalendarLink {
  const GoogleCalendarLink._();

  static const _rruleDays = {
    1: 'MO',
    2: 'TU',
    3: 'WE',
    4: 'TH',
    5: 'FR',
    6: 'SA',
    7: 'SU',
  };

  /// Builds a Google Calendar template URI that opens the Google Calendar app
  /// (or web fallback) pre-filled with title, dates, details, and RRULE.
  static Uri buildUri(TaskItem task) {
    final baseDate = task.scheduledDate ?? DateTime.now();
    final params = <String, String>{
      'action': 'TEMPLATE',
      'text': task.title,
      'dates': _formatDatesParam(baseDate, task.startMinutes, task.endMinutes),
    };

    if (task.description != null && task.description!.trim().isNotEmpty) {
      params['details'] = task.description!.trim();
    }

    final rrule = _buildRrule(task);
    if (rrule != null) {
      params['recur'] = rrule;
    }

    return Uri.https('calendar.google.com', '/calendar/render', params);
  }

  static String _formatDatesParam(
    DateTime date,
    int? startMinutes,
    int? endMinutes,
  ) {
    if (startMinutes == null) {
      final startStr = _ymd(date);
      final nextDay = DateTime(date.year, date.month, date.day + 1);
      return '$startStr/${_ymd(nextDay)}';
    }
    final startDt = DateTime(
      date.year,
      date.month,
      date.day,
      startMinutes ~/ 60,
      startMinutes % 60,
    );
    final effectiveEndMinutes = endMinutes ?? (startMinutes + 60);
    final endDt = DateTime(
      date.year,
      date.month,
      date.day,
      effectiveEndMinutes ~/ 60,
      effectiveEndMinutes % 60,
    );
    return '${_ymdHms(startDt)}/${_ymdHms(endDt)}';
  }

  static String? _buildRrule(TaskItem task) {
    final until = task.repeatEndDate != null
        ? ';UNTIL=${_ymd(task.repeatEndDate!)}T235959Z'
        : '';

    switch (task.repeatRule) {
      case RepeatRule.none:
      case RepeatRule.customDates:
        return null;
      case RepeatRule.daily:
        return 'RRULE:FREQ=DAILY$until';
      case RepeatRule.weekly:
        return 'RRULE:FREQ=WEEKLY$until';
      case RepeatRule.monthly:
        return 'RRULE:FREQ=MONTHLY$until';
      case RepeatRule.weeklyDays:
        final codes = task.repeatWeekdays
            .where(_rruleDays.containsKey)
            .map((d) => _rruleDays[d]!)
            .toList();
        if (codes.isEmpty) return null;
        return 'RRULE:FREQ=WEEKLY;BYDAY=${codes.join(',')}$until';
    }
  }

  static String _ymd(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y$m$day';
  }

  static String _ymdHms(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '${_ymd(d)}T$h${min}00';
  }
}
