import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/google_calendar_link.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/widgets/template_link_chip.dart';
import 'package:url_launcher/url_launcher.dart';

class ScheduleTimelineItem extends StatelessWidget {
  const ScheduleTimelineItem({
    super.key,
    required this.task,
    required this.isOverlapping,
    required this.onToggle,
    required this.onTap,
    this.templates = const [],
    this.onOpenTemplate,
  });

  final TaskItem task;
  final bool isOverlapping;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final List<PersonalTemplate> templates;
  final VoidCallback? onOpenTemplate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeLabel = task.startMinutes != null
        ? formatMinutesOfDay(task.startMinutes!)
        : 'ทั้งวัน';
    final endLabel =
        task.endMinutes != null ? formatMinutesOfDay(task.endMinutes!) : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 58,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(height: 10),
                Text(
                  timeLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
                if (endLabel != null)
                  Text(
                    endLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              color: isOverlapping
                  ? theme.colorScheme.tertiaryContainer.withValues(alpha: 0.55)
                  : null,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        width: 4,
                        color: task.isCompleted
                            ? theme.colorScheme.outlineVariant
                            : isOverlapping
                                ? theme.colorScheme.tertiary
                                : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: task.isCompleted,
                        onChanged: (_) => onToggle(),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (isOverlapping ||
                                task.repeatRule != RepeatRule.none) ...[
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (isOverlapping)
                                    Text(
                                      'เวลาทับซ้อน',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.tertiary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  if (task.repeatRule != RepeatRule.none)
                                    Text(
                                      task.repeatRule.label,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            if (onOpenTemplate != null)
                              TemplateLinkChip(
                                templateId: task.personalTemplateId,
                                templates: templates,
                                onOpenTemplate: onOpenTemplate!,
                              ),
                          ],
                        ),
                      ),
                      if (task.scheduledDate != null)
                        IconButton(
                          tooltip: 'เพิ่มลง Google Calendar',
                          icon: const Icon(
                            Icons.event_available_outlined,
                            size: 20,
                          ),
                          onPressed: () => launchUrl(
                            GoogleCalendarLink.buildUri(task),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
