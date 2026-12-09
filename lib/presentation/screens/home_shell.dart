import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/services/notification_service.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/notes_notifier.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';
import 'package:ps_track/presentation/screens/backup_screen.dart';
import 'package:ps_track/presentation/screens/notes_screen.dart';
import 'package:ps_track/presentation/screens/schedule_screen.dart';
import 'package:ps_track/presentation/screens/tasks_screen.dart';
import 'package:ps_track/presentation/widgets/note_editor_sheet.dart';
import 'package:ps_track/presentation/widgets/task_editor_sheet.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0;
  StreamSubscription<NotificationActionEvent>? _notifSub;

  static const _titles = ['งานของฉัน', 'ตารางเวลา', 'โน้ตสั้น'];

  @override
  void initState() {
    super.initState();
    _notifSub = ref
        .read(notificationSchedulerProvider)
        .actionEvents
        .listen(_onNotificationEvent);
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
      final result = await showTaskEditorSheet(context, initialTask: task);
      if (result != null) {
        await ref.read(tasksProvider.notifier).saveTask(
              existing: task,
              title: result.title,
              description: result.description,
              scheduledDate: result.scheduledDate,
              startMinutes: result.startMinutes,
              endMinutes: result.endMinutes,
              repeatRule: result.repeatRule,
              reminderOffsetMinutes: result.reminderOffsetMinutes,
            );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tabIndex]),
        actions: [
          IconButton(
            tooltip: 'สำรองและกู้คืนข้อมูล',
            icon: const Icon(Icons.backup_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: const [
          TasksScreen(),
          ScheduleScreen(),
          NotesScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onQuickAdd,
        icon: const Icon(Icons.add),
        label: Text(_tabIndex == 2 ? 'จดโน้ต' : 'เพิ่มงาน'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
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
        ],
      ),
    );
  }

  Future<void> _onQuickAdd() async {
    if (_tabIndex == 2) {
      final result = await showNoteEditorSheet(context);
      if (result == null) return;
      await ref.read(notesProvider.notifier).saveNote(
            title: result.title,
            content: result.content,
            isPinned: result.isPinned,
          );
      return;
    }

    final defaultDate = _tabIndex == 1
        ? ref.read(selectedScheduleDateProvider)
        : DateTime.now();
    final result = await showTaskEditorSheet(context, defaultDate: defaultDate);
    if (result == null) return;
    final granted = await ref.read(tasksProvider.notifier).saveTask(
          title: result.title,
          description: result.description,
          scheduledDate: result.scheduledDate,
          startMinutes: result.startMinutes,
          endMinutes: result.endMinutes,
          repeatRule: result.repeatRule,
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
