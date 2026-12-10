import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/domain/logic/google_calendar_link.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';

void main() {
  final now = DateTime(2026, 12, 10, 9, 0);

  test('builds all-day Google Calendar URI without RRULE', () {
    final task = TaskItem(
      id: 't-1',
      title: 'Pay bills',
      description: 'Electricity & internet',
      scheduledDate: DateTime(2026, 12, 10),
      notificationId: 1,
      createdAt: now,
      updatedAt: now,
    );

    final uri = GoogleCalendarLink.buildUri(task);
    expect(uri.host, 'calendar.google.com');
    expect(uri.queryParameters['action'], 'TEMPLATE');
    expect(uri.queryParameters['text'], 'Pay bills');
    expect(uri.queryParameters['dates'], '20261210/20261211');
    expect(uri.queryParameters['details'], 'Electricity & internet');
    expect(uri.queryParameters['recur'], isNull);
  });

  test('builds timed Google Calendar URI with weeklyDays BYDAY + UNTIL RRULE', () {
    final task = TaskItem(
      id: 't-2',
      title: 'Gym session',
      scheduledDate: DateTime(2026, 12, 14),
      startMinutes: 1080, // 18:00
      endMinutes: 1170, // 19:30
      repeatRule: RepeatRule.weeklyDays,
      repeatWeekdays: const [1, 3, 5],
      repeatEndDate: DateTime(2026, 12, 31),
      notificationId: 2,
      createdAt: now,
      updatedAt: now,
    );

    final uri = GoogleCalendarLink.buildUri(task);
    expect(uri.queryParameters['dates'], '20261214T180000/20261214T193000');
    expect(
      uri.queryParameters['recur'],
      'RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR;UNTIL=20261231T235959Z',
    );
  });
}
