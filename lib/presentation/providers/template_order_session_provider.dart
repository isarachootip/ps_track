import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/providers/personal_templates_notifier.dart';

class ActiveTabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = index;
}

final activeTabIndexProvider =
    NotifierProvider<ActiveTabIndexNotifier, int>(ActiveTabIndexNotifier.new);

class ActiveOrderTaskIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setTaskId(String? taskId) => state = taskId;

  void clear() => state = null;
}

final activeOrderTaskIdProvider =
    NotifierProvider<ActiveOrderTaskIdNotifier, String?>(
  ActiveOrderTaskIdNotifier.new,
);

/// Jumps from any tab/notification directly into the Personal tab
/// with the linked template selected and the active-order banner armed.
bool openTemplateOrderFromTask(WidgetRef ref, TaskItem task) {
  final templateId = task.personalTemplateId;
  if (templateId == null || templateId.isEmpty) return false;

  final templates =
      ref.read(personalTemplatesProvider).asData?.value.templates ?? const [];
  final exists = templates.any((t) => t.id == templateId);
  if (!exists) return false;

  ref.read(personalTemplatesProvider.notifier).selectTemplate(templateId);
  ref.read(activeOrderTaskIdProvider.notifier).setTaskId(task.id);
  ref.read(activeTabIndexProvider.notifier).setTab(3);
  return true;
}
