import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/main.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';

class _InMemoryTaskRepository implements TaskRepository {
  final Map<String, TaskItem> _store = {};

  @override
  Future<List<TaskItem>> getAllTasks() async => _store.values.toList();

  @override
  Future<TaskItem?> getTaskById(String id) async => _store[id];

  @override
  Future<void> upsertTask(TaskItem task) async => _store[task.id] = task;

  @override
  Future<void> upsertTasksBatch(List<TaskItem> tasks) async {
    for (final t in tasks) {
      _store[t.id] = t;
    }
  }

  @override
  Future<void> deleteTask(String id) async => _store.remove(id);

  @override
  Future<List<TaskItem>> deleteTaskSeriesFromDate(
    String groupId,
    DateTime fromDate,
  ) async {
    final norm = normalizeDate(fromDate);
    final removed = _store.values
        .where(
          (t) =>
              t.recurrenceGroupId == groupId &&
              t.scheduledDate != null &&
              !normalizeDate(t.scheduledDate!).isBefore(norm),
        )
        .toList();
    for (final t in removed) {
      _store.remove(t.id);
    }
    return removed;
  }

  @override
  Future<List<TaskItem>> replaceTaskSeriesFromDate({
    required String groupId,
    required DateTime fromDate,
    required List<TaskItem> replacement,
  }) async {
    final removed = await deleteTaskSeriesFromDate(groupId, fromDate);
    await upsertTasksBatch(replacement);
    return removed;
  }
}

class _InMemoryNoteRepository implements NoteRepository {
  final Map<String, NoteItem> _store = {};

  @override
  Future<List<NoteItem>> getAllNotes() async {
    final list = _store.values.toList();
    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  @override
  Future<void> upsertNote(NoteItem note) async => _store[note.id] = note;

  @override
  Future<void> deleteNote(String id) async => _store.remove(id);
}

class _FakeNotificationScheduler implements NotificationScheduler {
  final _controller = StreamController<NotificationActionEvent>.broadcast();

  @override
  Stream<NotificationActionEvent> get actionEvents => _controller.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleForTask(TaskItem task) async {}

  @override
  Future<void> scheduleSnooze(TaskItem task, Duration delay) async {}

  @override
  Future<void> cancelForTask(int notificationId) async {}

  @override
  Future<void> rescheduleAll(List<TaskItem> tasks) async {}

  void dispose() => _controller.close();
}

void main() {
  testWidgets('compact phone layout uses NavigationBar and supports Undo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final taskRepo = _InMemoryTaskRepository();
    final noteRepo = _InMemoryNoteRepository();
    final fakeNotif = _FakeNotificationScheduler();
    addTearDown(fakeNotif.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(taskRepo),
          noteRepositoryProvider.overrideWithValue(noteRepo),
          notificationSchedulerProvider.overrideWithValue(fakeNotif),
        ],
        child: const PsTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.text('เพิ่มงาน'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'เตรียมสไลด์ประชุม');
    await tester.tap(find.text('บันทึก'));
    await tester.pumpAndSettle();

    expect(find.text('เตรียมสไลด์ประชุม'), findsOneWidget);

    await tester.tap(find.byTooltip('ลบงาน'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('เตรียมสไลด์ประชุม'), findsOneWidget);
  });

  testWidgets('tablet/wide layout switches to NavigationRail without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final taskRepo = _InMemoryTaskRepository();
    final noteRepo = _InMemoryNoteRepository();
    final fakeNotif = _FakeNotificationScheduler();
    addTearDown(fakeNotif.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(taskRepo),
          noteRepositoryProvider.overrideWithValue(noteRepo),
          notificationSchedulerProvider.overrideWithValue(fakeNotif),
        ],
        child: const PsTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Switch to Schedule tab on tablet (2-pane layout)
    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();
    expect(find.text('ไม่มีตารางเวลาในวันนี้'), findsOneWidget);
  });
}
