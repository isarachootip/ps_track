import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';
import 'package:ps_track/presentation/widgets/task_editor_sheet.dart';
import 'package:ps_track/presentation/widgets/task_tile.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  bool _showCompleted = false;

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(taskFilterProvider);
    final tasksAsync = ref.watch(tasksProvider);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: LayoutBreakpoints.maxTaskListWidth,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<TaskFilter>(
                  segments: TaskFilter.values
                      .map((f) => ButtonSegment(value: f, label: Text(f.label)))
                      .toList(),
                  selected: {filter},
                  onSelectionChanged: (selected) {
                    ref
                        .read(taskFilterProvider.notifier)
                        .setFilter(selected.first);
                  },
                ),
              ),
            ),
            Expanded(
              child: tasksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) =>
                    Center(child: Text('โหลดข้อมูลไม่สำเร็จ: $err')),
                data: (allTasks) {
                  final active =
                      filterActiveTasks(allTasks, filter, DateTime.now());
                  final completed = allTasks
                      .where((t) => t.isCompleted)
                      .toList()
                    ..sort(
                      (a, b) => (b.completedAt ?? b.updatedAt)
                          .compareTo(a.completedAt ?? a.updatedAt),
                    );

                  if (active.isEmpty && completed.isEmpty) {
                    return const _EmptyTasksPlaceholder();
                  }

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    children: [
                      if (active.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              'ไม่มีงานค้างในหมวด "${filter.label}"',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      for (final task in active)
                        TaskTile(
                          task: task,
                          onToggle: () => ref
                              .read(tasksProvider.notifier)
                              .toggleComplete(task),
                          onTap: () => _editTask(task),
                          onDelete: () => _deleteWithUndo(task),
                        ),
                      if (completed.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () =>
                              setState(() => _showCompleted = !_showCompleted),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _showCompleted
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'เสร็จแล้ว (${completed.length})',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showCompleted)
                          for (final task in completed)
                            TaskTile(
                              task: task,
                              onToggle: () => ref
                                  .read(tasksProvider.notifier)
                                  .toggleComplete(task),
                              onTap: () => _editTask(task),
                              onDelete: () => _deleteWithUndo(task),
                            ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editTask(TaskItem task) async {
    var scope = RecurrenceEditScope.singleOnly;
    if (task.isPartOfSeries) {
      final chosen = await showRecurrenceScopeDialog(
        context,
        actionTitle: 'แก้ไขงานทำซ้ำ',
      );
      if (chosen == null || !mounted) return;
      scope = chosen;
    }

    final result = await showTaskEditorSheet(context, initialTask: task);
    if (result == null) return;
    final granted = await ref.read(tasksProvider.notifier).saveTask(
          existing: task,
          editScope: scope,
          title: result.title,
          description: result.description,
          scheduledDate: result.scheduledDate,
          startMinutes: result.startMinutes,
          endMinutes: result.endMinutes,
          repeatRule: result.repeatRule,
          repeatEndDate: result.repeatEndDate,
          repeatWeekdays: result.repeatWeekdays,
          customDates: result.customDates,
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

  Future<void> _deleteWithUndo(TaskItem task) async {
    var scope = RecurrenceEditScope.singleOnly;
    if (task.isPartOfSeries) {
      final chosen = await showRecurrenceScopeDialog(
        context,
        actionTitle: 'ลบงานทำซ้ำ',
      );
      if (chosen == null || !mounted) return;
      scope = chosen;
    }

    final removed =
        await ref.read(tasksProvider.notifier).deleteTask(task, scope: scope);
    if (!mounted) return;
    final label = removed.length > 1
        ? 'ลบ "${task.title}" (${removed.length} รายการ) แล้ว'
        : 'ลบ "${task.title}" แล้ว';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(label),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () =>
                ref.read(tasksProvider.notifier).restoreTasks(removed),
          ),
        ),
      );
  }
}

class _EmptyTasksPlaceholder extends StatelessWidget {
  const _EmptyTasksPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 56,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text(
            'ยังไม่มีงานในรายการ',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'กดปุ่ม + เพื่อเพิ่มงานหรือตารางเวลาใหม่',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
