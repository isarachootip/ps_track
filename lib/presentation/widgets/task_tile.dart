import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/google_calendar_link.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/widgets/linkified_text.dart';
import 'package:ps_track/presentation/widgets/template_link_chip.dart';
import 'package:url_launcher/url_launcher.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onTap,
    required this.onDelete,
    this.templates = const [],
    this.onOpenTemplate,
  });

  final TaskItem task;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final List<PersonalTemplate> templates;
  final VoidCallback? onOpenTemplate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overdue = task.isOverdue(DateTime.now());
    final metaParts = _buildMetaParts();

    return Dismissible(
      key: ValueKey('task_${task.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(Icons.delete_outline, color: theme.colorScheme.onErrorContainer),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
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
                      : overdue
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: task.isCompleted,
                  onChanged: (_) => onToggle(),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),
                      Text(
                        task.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isCompleted
                              ? theme.colorScheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                      if (task.description != null &&
                          task.description!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        LinkifiedText(
                          text: task.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (metaParts.isNotEmpty || overdue) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (overdue)
                              _MetaBadge(
                                icon: Icons.warning_amber_rounded,
                                label: 'เลยกำหนด',
                                color: theme.colorScheme.onErrorContainer,
                                backgroundColor:
                                    theme.colorScheme.errorContainer,
                              ),
                            for (final part in metaParts) part,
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
                    icon: const Icon(Icons.event_available_outlined, size: 20),
                    onPressed: () => launchUrl(
                      GoogleCalendarLink.buildUri(task),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                IconButton(
                  tooltip: 'ลบงาน',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMetaParts() {
    final widgets = <Widget>[];
    if (task.scheduledDate != null) {
      final dateStr = DateFormat('d MMM').format(task.scheduledDate!);
      final timeStr = task.startMinutes != null
          ? (task.endMinutes != null
              ? ' • ${formatMinutesOfDay(task.startMinutes!)}–${formatMinutesOfDay(task.endMinutes!)}'
              : ' • ${formatMinutesOfDay(task.startMinutes!)}')
          : '';
      widgets.add(_MetaBadge(icon: Icons.schedule, label: '$dateStr$timeStr'));
    }
    if (task.repeatRule != RepeatRule.none) {
      widgets.add(_MetaBadge(icon: Icons.repeat, label: task.repeatRule.label));
    }
    if (task.reminderOffsetMinutes != null) {
      final label = task.reminderOffsetMinutes == 0
          ? 'เตือนตรงเวลา'
          : 'ก่อน ${task.reminderOffsetMinutes} นาที';
      widgets.add(_MetaBadge(icon: Icons.notifications_active_outlined, label: label));
    }
    return widgets;
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
    this.color,
    this.backgroundColor,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = color ?? scheme.onPrimaryContainer;
    final bg = backgroundColor ??
        scheme.primaryContainer.withValues(alpha: 0.65);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
