import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/task_item.dart';

class PersonalActiveOrderBanner extends StatelessWidget {
  const PersonalActiveOrderBanner({
    super.key,
    required this.task,
    required this.onMarkDone,
    required this.onDismiss,
  });

  final TaskItem task;
  final VoidCallback onMarkDone;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dateStr = task.scheduledDate != null
        ? DateFormat('d MMM yyyy').format(task.scheduledDate!)
        : 'ไม่ระบุวัน';
    final timeStr = task.startMinutes != null
        ? ' • ${formatMinutesOfDay(task.startMinutes!)}'
        : '';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_note_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'ปิดแถบงาน',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18),
                onPressed: onDismiss,
              ),
            ],
          ),
          Text(
            '$dateStr$timeStr',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (task.isClosed)
            Row(
              children: [
                Icon(Icons.check_circle, size: 16, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  'ทำเครื่องหมายว่าสั่งแล้ว',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onMarkDone,
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('ทำเครื่องหมายว่าสั่งแล้ว'),
              ),
            ),
        ],
      ),
    );
  }
}
