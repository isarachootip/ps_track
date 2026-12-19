// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy_material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/personal_templates_notifier.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';
import 'package:ps_track/presentation/providers/template_order_session_provider.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';
import 'package:ps_track/presentation/widgets/schedule_timeline_item.dart';
import 'package:ps_track/presentation/widgets/task_editor_sheet.dart';
import 'package:table_calendar/table_calendar.dart' hide normalizeDate;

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
    final templates = ref
            .watch(personalTemplatesProvider)
            .asData
            ?.value
            .templates ??
        const <PersonalTemplate>[];
    final isExpanded = LayoutBreakpoints.isExpanded(context);

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('โหลดตารางเวลาไม่สำเร็จ: $err')),
      data: (allTasks) {
        final openTasks = allTasks.where((t) => !t.isClosed).toList();
        final dayTasks = openTasks
            .where((t) => isSameDayDate(t.scheduledDate, selectedDay))
            .toList()
          ..sort(compareTasksChronologically);
        final overlappingIds = findOverlappingTaskIds(dayTasks);

        final calendarWidget = _buildCalendar(
          context,
          selectedDay,
          openTasks,
          isExpanded: isExpanded,
        );
        final timelineWidget = _buildTimeline(
          context,
          selectedDay,
          dayTasks,
          overlappingIds,
          templates,
        );

        if (isExpanded) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 360,
                child: SingleChildScrollView(child: calendarWidget),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: timelineWidget),
            ],
          );
        }

        return Column(
          children: [
            calendarWidget,
            const Divider(height: 1),
            Expanded(child: timelineWidget),
          ],
        );
      },
    );
  }

  Widget _buildCalendar(
    BuildContext context,
    DateTime selectedDay,
    List<TaskItem> allTasks, {
    required bool isExpanded,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final maskedDates = <String>{
      for (final t in allTasks)
        if (!t.isClosed && t.scheduledDate != null)
          formatDateIso(normalizeDate(t.scheduledDate!)),
    };
    return legacy_material.Material(
      type: legacy_material.MaterialType.transparency,
      child: TableCalendar<TaskItem>(
        firstDay: DateTime(2020, 1, 1),
        lastDay: DateTime(2035, 12, 31),
        focusedDay: selectedDay,
        calendarFormat: isExpanded ? CalendarFormat.month : _format,
        availableCalendarFormats: const {
          CalendarFormat.week: 'สัปดาห์',
          CalendarFormat.month: 'เดือน',
        },
        selectedDayPredicate: (day) => isSameDayDate(day, selectedDay),
        eventLoader: (day) => allTasks
            .where((t) => !t.isClosed && isSameDayDate(t.scheduledDate, day))
            .toList(),
        onDaySelected: (selected, _) {
          ref.read(selectedScheduleDateProvider.notifier).setDate(selected);
        },
        onFormatChanged: (format) => setState(() => _format = format),
        headerStyle: HeaderStyle(
          formatButtonVisible: !isExpanded,
          titleCentered: false,
        ),
        calendarBuilders: CalendarBuilders<TaskItem>(
          defaultBuilder: (ctx, day, focused) {
            final isMasked =
                maskedDates.contains(formatDateIso(normalizeDate(day)));
            if (!isMasked) return null;
            return Container(
              margin: const EdgeInsets.all(4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          },
        ),
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(
            color: scheme.secondaryContainer.withValues(alpha: 0.85),
            shape: BoxShape.circle,
          ),
          todayTextStyle: TextStyle(
            color: scheme.onSecondaryContainer,
            fontWeight: FontWeight.w700,
          ),
          selectedDecoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
          ),
          markerDecoration: BoxDecoration(
            color: scheme.secondary,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  Widget _buildTimeline(
    BuildContext context,
    DateTime selectedDay,
    List<TaskItem> dayTasks,
    Set<String> overlappingIds,
    List<PersonalTemplate> templates,
  ) {
    return Column(
      children: [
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
                      templates: templates,
                      isOverlapping: overlappingIds.contains(task.id),
                      onOpenTemplate: () =>
                          openTemplateOrderFromTask(ref, task),
                      onToggle: () => ref
                          .read(tasksProvider.notifier)
                          .toggleComplete(task),
                      onTap: () => _editTask(task, templates),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _editTask(
    TaskItem task,
    List<PersonalTemplate> templates,
  ) async {
    var scope = RecurrenceEditScope.singleOnly;
    if (task.isPartOfSeries) {
      final chosen = await showRecurrenceScopeDialog(
        context,
        actionTitle: 'แก้ไขงานทำซ้ำ',
      );
      if (chosen == null || !mounted) return;
      scope = chosen;
    }

    final result = await showTaskEditorSheet(
      context,
      initialTask: task,
      templates: templates,
    );
    if (result == null) return;
    await ref.read(tasksProvider.notifier).saveTask(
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
          personalTemplateId: result.personalTemplateId,
          reminderOffsetMinutes: result.reminderOffsetMinutes,
        );
  }
}
