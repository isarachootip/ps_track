import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/models/personal_template.dart';

class TemplateLinkChip extends StatelessWidget {
  const TemplateLinkChip({
    super.key,
    required this.templateId,
    required this.templates,
    required this.onOpenTemplate,
  });

  final String? templateId;
  final List<PersonalTemplate> templates;
  final VoidCallback onOpenTemplate;

  @override
  Widget build(BuildContext context) {
    if (templateId == null || templateId!.isEmpty) {
      return const SizedBox.shrink();
    }

    PersonalTemplate? matched;
    for (final t in templates) {
      if (t.id == templateId) {
        matched = t;
        break;
      }
    }

    final theme = Theme.of(context);
    if (matched == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 14,
                color: theme.colorScheme.onTertiaryContainer,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Template นี้ถูกปิดใช้งานหรือถูกลบแล้ว',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: ActionChip(
        avatar: Icon(
          Icons.assignment_outlined,
          size: 16,
          color: theme.colorScheme.primary,
        ),
        label: Text(
          'เปิดสั่งวัตถุดิบ (${matched.code})',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onPressed: onOpenTemplate,
      ),
    );
  }
}
