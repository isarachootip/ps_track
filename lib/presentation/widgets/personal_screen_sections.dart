import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/models/personal_template.dart';

class PersonalTemplateSelectorBar extends StatelessWidget {
  const PersonalTemplateSelectorBar({
    super.key,
    required this.templates,
    required this.selectedId,
    required this.onSelect,
  });

  final List<PersonalTemplate> templates;
  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        itemCount: templates.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final tpl = templates[index];
          return ChoiceChip(
            label: Text('${tpl.code} • ${tpl.name}'),
            selected: tpl.id == selectedId,
            onSelected: (_) => onSelect(tpl.id),
          );
        },
      ),
    );
  }
}

class PersonalTemplateHeaderBar extends StatelessWidget {
  const PersonalTemplateHeaderBar({
    super.key,
    required this.template,
    required this.onSchedule,
    required this.onReset,
  });

  final PersonalTemplate template;
  final VoidCallback onSchedule;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              template.description?.isNotEmpty == true
                  ? template.description!
                  : '${template.name} (${template.code})',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton.icon(
            onPressed: onSchedule,
            icon: const Icon(Icons.event_repeat_outlined, size: 18),
            label: const Text('ตั้งตาราง'),
          ),
          TextButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('รีเซ็ต'),
          ),
        ],
      ),
    );
  }
}

class PersonalOrderActionBar extends StatelessWidget {
  const PersonalOrderActionBar({
    super.key,
    required this.enabled,
    required this.onCopy,
    required this.onShare,
  });

  final bool enabled;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: enabled ? onCopy : null,
              icon: const Icon(Icons.copy_outlined, size: 18),
              label: const Text('คัดลอกข้อความ'),
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: enabled ? onShare : null,
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('แชร์'),
          ),
        ],
      ),
    );
  }
}

class PersonalEmptyState extends StatelessWidget {
  const PersonalEmptyState({super.key, required this.onSync});

  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 48,
              color: theme.colorScheme.primary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              'ยังไม่มี Template ส่วนตัว',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'ตั้งค่า Template (เช่น Raw1 สั่งวัตถุดิบ) ได้ที่ระบบหลังบ้านแล้วกดซิงค์ข้อมูล',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onSync,
              icon: const Icon(Icons.sync, size: 18),
              label: const Text('ซิงค์ข้อมูล'),
            ),
          ],
        ),
      ),
    );
  }
}
