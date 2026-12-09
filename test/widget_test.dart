import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/notification_service.dart';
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
  Future<void> deleteTask(String id) async => _store.remove(id);

  @override
  Future<TaskItem> completeRecurringTask({
    required TaskItem current,
    required TaskItem completedRecord,
    required TaskItem nextOccurrence,
  }) async {
    _store[completedRecord.id] = completedRecord;
    _store[nextOccurrence.id] = nextOccurrence;
    return nextOccurrence;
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
  testWidgets('creates a task, deletes with Undo, and creates a quick note', (
    tester,
  ) async {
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

    expect(find.text('ยังไม่มีงานในรายการ'), findsOneWidget);

    // Quick Add a Task
    await tester.tap(find.text('เพิ่มงาน'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'เตรียมสไลด์ประชุม');
    await tester.tap(find.text('บันทึก'));
    await tester.pumpAndSettle();

    expect(find.text('เตรียมสไลด์ประชุม'), findsOneWidget);

    // Delete and tap Undo
    await tester.tap(find.byTooltip('ลบงาน'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('เตรียมสไลด์ประชุม'), findsOneWidget);

    // Switch to Notes tab and add a Quick Note
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('จดโน้ต'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(1), 'ไอเดียแอป');
    await tester.enterText(find.byType(TextField).at(2), 'จดไวๆ ออฟไลน์');
    await tester.tap(find.text('บันทึกโน้ต'));
    await tester.pumpAndSettle();

    expect(find.text('ไอเดียแอป'), findsOneWidget);
    expect(find.text('จดโน้ต'), findsOneWidget);
  });
}
