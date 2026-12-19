import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/notes_notifier.dart';
import 'package:ps_track/presentation/providers/personal_templates_notifier.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';
import 'package:ps_track/presentation/providers/template_order_session_provider.dart';
import 'package:ps_track/presentation/screens/backup_screen.dart';
import 'package:ps_track/presentation/screens/notes_screen.dart';
import 'package:ps_track/presentation/screens/personal_screen.dart';
import 'package:ps_track/presentation/screens/schedule_screen.dart';
import 'package:ps_track/presentation/screens/tasks_screen.dart';
import 'package:ps_track/presentation/theme/app_theme.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';
import 'package:ps_track/presentation/widgets/note_editor_sheet.dart';
import 'package:ps_track/presentation/widgets/task_editor_sheet.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  StreamSubscription<NotificationActionEvent>? _notifSub;

  static const _titles = ['Put & Track', 'ตารางเวลา', 'โน้ตสั้น', 'ส่วนตัว'];

  @override
  void initState() {
    super.initState();
    _notifSub = ref
        .read(notificationSchedulerProvider)
        .actionEvents
        .listen(_onNotificationEvent);
    Future.microtask(
      () => ref.read(syncProvider.notifier).syncNow(silent: true),
    );
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  Future<void> _onNotificationEvent(NotificationActionEvent event) async {
    if (event.actionId == LocalNotificationService.actionDone) {
      await ref.read(tasksProvider.notifier).markDoneById(event.taskId);
      return;
    }
    if (event.actionId == LocalNotificationService.actionSnooze15) {
      await ref
          .read(tasksProvider.notifier)
          .snoozeById(event.taskId, const Duration(minutes: 15));
      return;
    }

    final task = await ref.read(taskRepositoryProvider).getTaskById(event.taskId);
    if (task != null && mounted) {
      if (openTemplateOrderFromTask(ref, task)) {
        return;
      }
      final templates = ref
              .read(personalTemplatesProvider)
              .asData
              ?.value
              .templates ??
          const <PersonalTemplate>[];
      final result = await showTaskEditorSheet(
        context,
        initialTask: task,
        templates: templates,
      );
      if (result != null) {
        await ref.read(tasksProvider.notifier).saveTask(
              existing: task,
              title: result.title,
              description: result.description,
              scheduledDate: result.scheduledDate,
              startMinutes: result.startMinutes,
              endMinutes: result.endMinutes,
              repeatRule: result.repeatRule,
              repeatEndDate: result.repeatEndDate,
              repeatWeekdays: result.repeatWeekdays,
              customDates: result.customDates,
              personalTemplateId: result.personalTemplateId,
              reminderOffsetMinutes: result.reminderOffsetMinutes,
            );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabIndex = ref.watch(activeTabIndexProvider);
    final isExpanded = LayoutBreakpoints.isExpanded(context);
    final syncState = ref.watch(syncProvider);
    final brightness = Theme.of(context).brightness;
    final tabTheme = AppTheme.forTab(tabIndex, brightness);
    final content = IndexedStack(
      index: tabIndex,
      children: const [
        TasksScreen(),
        ScheduleScreen(),
        NotesScreen(),
        PersonalScreen(),
      ],
    );

    return AnimatedTheme(
      data: tabTheme,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: Scaffold(
      appBar: AppBar(
        title: Text(_titles[tabIndex]),
        actions: [
          IconButton(
            tooltip: syncState.status == SyncStatus.offline
                ? 'โหมดออฟไลน์ — แตะเพื่อซิงค์ใหม่'
                : 'ซิงค์ข้อมูลกับเซิร์ฟเวอร์',
            icon: syncState.status == SyncStatus.syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    syncState.status == SyncStatus.offline
                        ? Icons.cloud_off_outlined
                        : Icons.cloud_done_outlined,
                  ),
            onPressed: syncState.status == SyncStatus.syncing
                ? null
                : () => ref.read(syncProvider.notifier).syncNow(),
          ),
          IconButton(
            tooltip: 'ตั้งค่า & สำรองข้อมูล',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: isExpanded
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: tabIndex,
                    labelType: NavigationRailLabelType.all,
                    leading: tabIndex == 3
                        ? null
                        : Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: FloatingActionButton(
                              heroTag: 'rail_fab',
                              onPressed: () => _onQuickAdd(tabIndex),
                              tooltip: tabIndex == 2 ? 'จดโน้ต' : 'เพิ่มงาน',
                              child: const Icon(Icons.add),
                            ),
                          ),
                    onDestinationSelected: (idx) =>
                        ref.read(activeTabIndexProvider.notifier).setTab(idx),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.check_box_outlined),
                        selectedIcon: Icon(Icons.check_box),
                        label: Text('Tasks'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.calendar_month_outlined),
                        selectedIcon: Icon(Icons.calendar_month),
                        label: Text('Schedule'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.sticky_note_2_outlined),
                        selectedIcon: Icon(Icons.sticky_note_2),
                        label: Text('Notes'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.assignment_outlined),
                        selectedIcon: Icon(Icons.assignment),
                        label: Text('Personal'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      floatingActionButton: isExpanded || tabIndex == 3
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _onQuickAdd(tabIndex),
              icon: const Icon(Icons.add),
              label: Text(tabIndex == 2 ? 'จดโน้ต' : 'เพิ่มงาน'),
            ),
      bottomNavigationBar: isExpanded
          ? null
          : NavigationBar(
              selectedIndex: tabIndex,
              onDestinationSelected: (idx) =>
                  ref.read(activeTabIndexProvider.notifier).setTab(idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.check_box_outlined),
                  selectedIcon: Icon(Icons.check_box),
                  label: 'Tasks',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: 'Schedule',
                ),
                NavigationDestination(
                  icon: Icon(Icons.sticky_note_2_outlined),
                  selectedIcon: Icon(Icons.sticky_note_2),
                  label: 'Notes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment),
                  label: 'Personal',
                ),
              ],
            ),
      ),
    );
  }

  Future<void> _onQuickAdd(int tabIndex) async {
    if (tabIndex == 2) {
      final result = await showNoteEditorSheet(context);
      if (result == null) return;
      await ref.read(notesProvider.notifier).saveNote(
            title: result.title,
            content: result.content,
            isPinned: result.isPinned,
            colorIndex: result.colorIndex,
          );
      return;
    }

    final defaultDate = tabIndex == 1
        ? ref.read(selectedScheduleDateProvider)
        : DateTime.now();
    final templates = ref
            .read(personalTemplatesProvider)
            .asData
            ?.value
            .templates ??
        const <PersonalTemplate>[];
    final result = await showTaskEditorSheet(
      context,
      defaultDate: defaultDate,
      templates: templates,
    );
    if (result == null) return;
    final granted = await ref.read(tasksProvider.notifier).saveTask(
          title: result.title,
          description: result.description,
          scheduledDate: result.scheduledDate,
          startMinutes: result.startMinutes,
          endMinutes: result.endMinutes,
          repeatRule: result.repeatRule,
          repeatEndDate: result.repeatEndDate,
          repeatWeekdays: result.repeatWeekdays,
          customDates: result.customDates,
          personalTemplateId: result.personalTemplateId,
          reminderOffsetMinutes: result.reminderOffsetMinutes,
        );
    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('บันทึกงานแล้ว แต่ยังไม่ได้อนุญาตการแจ้งเตือนในเครื่อง'),
        ),
      );
    }
  }
}
