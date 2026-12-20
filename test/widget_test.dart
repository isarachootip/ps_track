import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/data/repositories/personal_template_repository.dart';
import 'package:ps_track/data/repositories/task_repository.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/data/services/sync_service.dart';
import 'package:ps_track/data/services/token_storage.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/domain/models/personal_template.dart';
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

class _InMemoryPersonalTemplateRepository
    implements PersonalTemplateRepository {
  _InMemoryPersonalTemplateRepository([List<PersonalTemplate>? initial])
      : _templates = List<PersonalTemplate>.from(initial ?? const []);

  List<PersonalTemplate> _templates;
  final Map<String, Map<String, double>> _drafts = {};
  final Map<String, List<ManualOrderItem>> _manualItems = {};

  @override
  Future<List<PersonalTemplate>> getAllTemplates() async =>
      List<PersonalTemplate>.from(_templates);

  @override
  Future<void> replaceAllTemplates(List<PersonalTemplate> templates) async {
    _templates = List<PersonalTemplate>.from(templates);
  }

  @override
  Future<Map<String, Map<String, double>>> getAllDrafts() async => {
        for (final entry in _drafts.entries)
          entry.key: Map<String, double>.from(entry.value),
      };

  @override
  Future<void> saveDraftQuantity(
    String templateId,
    String itemId,
    double quantity,
  ) async {
    _drafts.putIfAbsent(templateId, () => <String, double>{})[itemId] =
        quantity;
  }

  @override
  Future<Map<String, List<ManualOrderItem>>> getAllManualItems() async => {
        for (final entry in _manualItems.entries)
          entry.key: List<ManualOrderItem>.from(entry.value),
      };

  @override
  Future<void> upsertManualItem(String templateId, ManualOrderItem item) async {
    final list = _manualItems.putIfAbsent(templateId, () => []);
    final idx = list.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.add(item);
    }
  }

  @override
  Future<void> deleteManualItem(String id) async {
    for (final list in _manualItems.values) {
      list.removeWhere((e) => e.id == id);
    }
  }

  @override
  Future<void> clearDraftForTemplate(String templateId) async {
    _drafts.remove(templateId);
    _manualItems.remove(templateId);
  }

  @override
  Future<void> clearAll() async {
    _templates.clear();
    _drafts.clear();
    _manualItems.clear();
  }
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
  testWidgets('unauthenticated user sees Google LoginScreen', (tester) async {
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
    expect(find.text('เข้าสู่ระบบด้วย Google'), findsOneWidget);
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
    final templateRepo = _InMemoryPersonalTemplateRepository();
    final fakeNotif = _FakeNotificationScheduler();
    addTearDown(fakeNotif.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(taskRepo),
          noteRepositoryProvider.overrideWithValue(noteRepo),
          personalTemplateRepositoryProvider.overrideWithValue(templateRepo),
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
    final templateRepo = _InMemoryPersonalTemplateRepository();
    final fakeNotif = _FakeNotificationScheduler();
    addTearDown(fakeNotif.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(taskRepo),
          noteRepositoryProvider.overrideWithValue(noteRepo),
          personalTemplateRepositoryProvider.overrideWithValue(templateRepo),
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

  testWidgets('Personal tab loads Raw1 template and adjusts qty with arrows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final taskRepo = _InMemoryTaskRepository();
    final noteRepo = _InMemoryNoteRepository();
    final templateRepo = _InMemoryPersonalTemplateRepository([
      PersonalTemplate(
        id: 'tpl-1',
        code: 'Raw1',
        name: 'สั่งวัตถุดิบ',
        category: 'สั่งวัตถุดิบ',
        updatedAt: DateTime(2026, 12, 19),
        items: const [
          PersonalTemplateItem(
            id: 'item-1',
            sortOrder: 0,
            name: 'ปลาดอลลี่',
            defaultQty: 4,
            unit: 'กิโล',
          ),
        ],
      ),
    ]);
    final fakeNotif = _FakeNotificationScheduler();
    addTearDown(fakeNotif.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(taskRepo),
          noteRepositoryProvider.overrideWithValue(noteRepo),
          personalTemplateRepositoryProvider.overrideWithValue(templateRepo),
          notificationSchedulerProvider.overrideWithValue(fakeNotif),
          tokenStorageProvider
              .overrideWithValue(_FakeTokenStorage(_signedInTokens)),
          syncServiceProvider.overrideWithValue(_NoopSyncService()),
        ],
        child: const PsTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Personal'));
    await tester.pumpAndSettle();

    expect(find.text('ปลาดอลลี่'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('กิโล'), findsOneWidget);

    await tester.tap(find.byTooltip('เพิ่มจำนวน ปลาดอลลี่'));
    await tester.pumpAndSettle();
    expect(find.text('5'), findsOneWidget);

    await tester.tap(find.text('รีเซ็ต'));
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
  });
}
