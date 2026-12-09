import 'package:material_ui/material_ui.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy_material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';
import 'package:ps_track/presentation/widgets/schedule_timeline_item.dart';
import 'package:ps_track/presentation/widgets/task_editor_sheet.dart';
import 'package:table_calendar/table_calendar.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  CalendarFormat _format = CalendarFormat.week;

  @override
  Widget build(BuildContext context) {
    final selectedDay = ref.watch(selectedScheduleDateProvider);
    final tasksAsync = ref.watch(tasksProvider);

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('โหลดตารางเวลาไม่สำเร็จ: $err')),
      data: (allTasks) {
        final dayTasks = allTasks
            .where((t) => isSameDayDate(t.scheduledDate, selectedDay))
            .toList()
          ..sort(compareTasksChronologically);
        final overlappingIds = findOverlappingTaskIds(dayTasks);

        return Column(
          children: [
            legacy_material.Material(
              type: legacy_material.MaterialType.transparency,
              child: TableCalendar<TaskItem>(
                firstDay: DateTime(2020, 1, 1),
                lastDay: DateTime(2035, 12, 31),
                focusedDay: selectedDay,
                calendarFormat: _format,
                availableCalendarFormats: const {
                  CalendarFormat.week: 'สัปดาห์',
                  CalendarFormat.month: 'เดือน',
                },
                selectedDayPredicate: (day) => isSameDayDate(day, selectedDay),
                eventLoader: (day) => allTasks
                    .where(
                      (t) => !t.isCompleted && isSameDayDate(t.scheduledDate, day),
                    )
                    .toList(),
                onDaySelected: (selected, _) {
                  ref
                      .read(selectedScheduleDateProvider.notifier)
                      .setDate(selected);
                },
                onFormatChanged: (format) => setState(() => _format = format),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: true,
                  titleCentered: false,
                ),
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  Text(
                    DateFormat('EEEE, d MMM yyyy').format(selectedDay),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Spacer(),
                  if (overlappingIds.isNotEmpty)
                    Text(
                      'มีช่วงเวลาทับซ้อน',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: dayTasks.isEmpty
                  ? Center(
                      child: Text(
                        'ไม่มีตารางเวลาในวันนี้',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                      itemCount: dayTasks.length,
                      itemBuilder: (context, index) {
                        final task = dayTasks[index];
                        return ScheduleTimelineItem(
                          task: task,
                          isOverlapping: overlappingIds.contains(task.id),
                          onToggle: () => ref
                              .read(tasksProvider.notifier)
                              .toggleComplete(task),
                          onTap: () => _editTask(task),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editTask(TaskItem task) async {
    final result = await showTaskEditorSheet(context, initialTask: task);
    if (result == null) return;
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
