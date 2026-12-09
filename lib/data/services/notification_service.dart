import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationActionEvent {
  const NotificationActionEvent({
    required this.taskId,
    required this.actionId,
  });

  final String taskId;
  final String? actionId;
}

abstract class NotificationScheduler {
  Stream<NotificationActionEvent> get actionEvents;

  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<void> scheduleForTask(TaskItem task);
  Future<void> scheduleSnooze(TaskItem task, Duration delay);
  Future<void> cancelForTask(int notificationId);
  Future<void> rescheduleAll(List<TaskItem> tasks);
}

class LocalNotificationService implements NotificationScheduler {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'ps_track_reminders';
  static const String channelName = 'Task Reminders';
  static const String actionDone = 'action_done';
  static const String actionSnooze15 = 'action_snooze_15';

  final FlutterLocalNotificationsPlugin _plugin;
  final _actionController =
      StreamController<NotificationActionEvent>.broadcast();
  bool _initialized = false;

  @override
  Stream<NotificationActionEvent> get actionEvents => _actionController.stream;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleResponse,
    );
    _initialized = true;
  }

  void _handleResponse(NotificationResponse response) {
    final taskId = response.payload;
    if (taskId == null || taskId.isEmpty) return;
    _actionController.add(
      NotificationActionEvent(taskId: taskId, actionId: response.actionId),
    );
  }

  @override
  Future<bool> requestPermissions() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  @override
  Future<void> scheduleForTask(TaskItem task) async {
    await cancelForTask(task.notificationId);
    final triggerAt = task.reminderDateTime;
    if (!task.hasReminder || triggerAt == null) return;
    if (!triggerAt.isAfter(DateTime.now())) return;

    await _scheduleAt(
      notificationId: task.notificationId,
      title: task.title,
      body: _buildBody(task),
      payload: task.id,
      when: triggerAt,
    );
  }

  @override
  Future<void> scheduleSnooze(TaskItem task, Duration delay) async {
    final when = DateTime.now().add(delay);
    await _scheduleAt(
      notificationId: task.notificationId,
      title: '${task.title} (เลื่อนเตือน)',
      body: _buildBody(task),
      payload: task.id,
      when: when,
    );
  }

  Future<void> _scheduleAt({
    required int notificationId,
    required String title,
    required String body,
    required String payload,
    required DateTime when,
  }) async {
    if (!_initialized) await initialize();
    final scheduled = tz.TZDateTime.from(when, tz.local);

    const androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'แจ้งเตือนงานและตารางเวลาส่วนตัว',
      importance: Importance.high,
      priority: Priority.high,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          actionDone,
          'เสร็จแล้ว',
          showsUserInterface: true,
        ),
        AndroidNotificationAction(
          actionSnooze15,
          'เลื่อน 15 นาที',
          showsUserInterface: true,
        ),
      ],
    );

    await _plugin.zonedSchedule(
      id: notificationId,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  @override
  Future<void> cancelForTask(int notificationId) async {
    if (!_initialized) return;
    await _plugin.cancel(id: notificationId);
  }

  static const int maxScheduledAlarms = 50;

  @override
  Future<void> rescheduleAll(List<TaskItem> tasks) async {
    if (!_initialized) await initialize();
    await _plugin.cancelAll();
    final now = DateTime.now();
    final upcoming = tasks
        .where((t) => t.hasReminder && t.reminderDateTime != null)
        .where((t) => t.reminderDateTime!.isAfter(now))
        .toList()
      ..sort((a, b) => a.reminderDateTime!.compareTo(b.reminderDateTime!));

    for (final task in upcoming.take(maxScheduledAlarms)) {
      await scheduleForTask(task);
    }
  }

  String _buildBody(TaskItem task) {
    final desc = task.description?.trim();
    if (desc != null && desc.isNotEmpty) return desc;
    return 'ถึงเวลากำหนดการที่คุณตั้งไว้แล้ว';
  }
}
