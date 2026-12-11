import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/data/services/sync_service.dart';
import 'package:ps_track/data/services/token_storage.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/main.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';

class _InMemoryTaskRepository implements TaskRepository {
  final Map<String, TaskItem> _store = {};

  @override
  Future<List<TaskItem>> getAllTasks({bool includeDeleted = false}) async {
    return _store.values
        .where((t) => includeDeleted || t.deletedAt == null)
        .toList();
  }

  @override
  Future<List<TaskItem>> getModifiedSince(DateTime? since) async =>
      _store.values.toList();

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
  Future<void> deleteTask(String id, {DateTime? now}) async =>
      _store.remove(id);

  @override
  Future<void> clearAllTasks() async => _store.clear();

  @override
  Future<List<TaskItem>> deleteTaskSeriesFromDate(
    String groupId,
    DateTime fromDate, {
    DateTime? now,
  }) async {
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
    DateTime? now,
  }) async {
    final removed = await deleteTaskSeriesFromDate(groupId, fromDate);
    await upsertTasksBatch(replacement);
    return removed;
  }
}

class _InMemoryNoteRepository implements NoteRepository {
  final Map<String, NoteItem> _store = {};

  @override
  Future<List<NoteItem>> getAllNotes({bool includeDeleted = false}) async {
    final list = _store.values
        .where((n) => includeDeleted || n.deletedAt == null)
        .toList();
    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  @override
  Future<List<NoteItem>> getModifiedSince(DateTime? since) async =>
      _store.values.toList();

  @override
  Future<void> upsertNote(NoteItem note) async => _store[note.id] = note;

  @override
  Future<void> upsertNotesBatch(List<NoteItem> notes) async {
    for (final n in notes) {
      _store[n.id] = n;
    }
  }

  @override
  Future<void> deleteNote(String id, {DateTime? now}) async =>
      _store.remove(id);

  @override
  Future<void> clearAllNotes() async => _store.clear();
}

class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage(this._tokens);

  StoredAuthTokens? _tokens;

  @override
  Future<StoredAuthTokens?> read() async => _tokens;

  @override
  Future<void> write(StoredAuthTokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;
}

class _NoopSyncService implements SyncService {
  @override
  Future<SyncResult?> syncNow() async => null;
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

const _signedInTokens = StoredAuthTokens(
  accessToken: 'test-access',
  refreshToken: 'test-refresh',
  email: 'tester@gmail.com',
  role: 'USER',
);

void main() {
  testWidgets('unauthenticated user sees Gmail OTP LoginScreen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(_FakeTokenStorage(null)),
          syncServiceProvider.overrideWithValue(_NoopSyncService()),
        ],
        child: const PsTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('เข้าสู่ระบบ Put & Track'), findsOneWidget);
    expect(find.text('ส่งรหัส OTP ทาง Gmail'), findsOneWidget);
  });

  testWidgets(
      'compact phone layout shows unclosed tasks only and supports Undo', (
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
          tokenStorageProvider
              .overrideWithValue(_FakeTokenStorage(_signedInTokens)),
          syncServiceProvider.overrideWithValue(_NoopSyncService()),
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
          tokenStorageProvider
              .overrideWithValue(_FakeTokenStorage(_signedInTokens)),
          syncServiceProvider.overrideWithValue(_NoopSyncService()),
        ],
        child: const PsTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();
    expect(find.text('ไม่มีตารางเวลาในวันนี้'), findsOneWidget);
  });
}
