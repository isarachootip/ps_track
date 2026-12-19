import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/models/personal_template.dart';

class TaskTemplatePicker extends StatelessWidget {
  const TaskTemplatePicker({
    super.key,
    required this.templates,
    required this.selectedTemplateId,
    required this.onChanged,
  });

  final List<PersonalTemplate> templates;
  final String? selectedTemplateId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasSelection =
        selectedTemplateId != null && selectedTemplateId!.isNotEmpty;
    final isMissing =
        hasSelection && !templates.any((t) => t.id == selectedTemplateId);

    return DropdownButtonFormField<String?>(
      initialValue: hasSelection ? selectedTemplateId : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'ผูก Personal Template (ไม่บังคับ)',
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('ไม่ผูก Template', overflow: TextOverflow.ellipsis),
        ),
        if (isMissing)
          DropdownMenuItem<String?>(
            value: selectedTemplateId,
            child: const Text(
              'Template เดิม (ถูกปิดใช้งานหรือถูกลบแล้ว)',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        for (final tpl in templates)
          DropdownMenuItem<String?>(
            value: tpl.id,
            child: Text(
              '${tpl.code} • ${tpl.name}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
