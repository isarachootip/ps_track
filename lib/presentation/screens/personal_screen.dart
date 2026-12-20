import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/personal_template_formatter.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/domain/models/task_status.dart';
import 'package:ps_track/presentation/providers/personal_templates_notifier.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
import 'package:ps_track/presentation/providers/tasks_notifier.dart';
import 'package:ps_track/presentation/providers/template_order_session_provider.dart';
import 'package:ps_track/presentation/widgets/add_manual_item_dialog.dart';
import 'package:ps_track/presentation/widgets/manual_order_item_tile.dart';
import 'package:ps_track/presentation/widgets/personal_active_order_banner.dart';
import 'package:ps_track/presentation/widgets/personal_screen_sections.dart';
import 'package:ps_track/presentation/widgets/task_editor_sheet.dart';
import 'package:ps_track/presentation/widgets/template_item_stepper_tile.dart';
import 'package:share_plus/share_plus.dart';

class PersonalScreen extends ConsumerWidget {
  const PersonalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(personalTemplatesProvider);
    final activeTaskId = ref.watch(activeOrderTaskIdProvider);
    final allTasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];

    TaskItem? activeOrderTask;
    if (activeTaskId != null) {
      for (final t in allTasks) {
        if (t.id == activeTaskId) {
          activeOrderTask = t;
          break;
        }
      }
    }

    return templatesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('โหลด Template ไม่สำเร็จ: $err')),
      data: (state) {
        final selected = state.selectedTemplate;
        if (selected == null) {
          return PersonalEmptyState(
            onSync: () => ref.read(syncProvider.notifier).syncNow(),
          );
        }

        final draft = state.draftFor(selected.id);
        final manualItems = state.manualItemsFor(selected.id);
        final orderText = formatTemplateOrderText(
          selected,
          draft,
          manualItems: manualItems,
        );
        final notifier = ref.read(personalTemplatesProvider.notifier);

        return Column(
          children: [
            if (activeOrderTask != null)
              PersonalActiveOrderBanner(
                task: activeOrderTask,
                onMarkDone: () => _markActiveTaskDone(
                  context,
                  ref,
                  activeOrderTask!,
                ),
                onDismiss: () =>
                    ref.read(activeOrderTaskIdProvider.notifier).clear(),
              ),
            PersonalTemplateSelectorBar(
              templates: state.templates,
              selectedId: selected.id,
              onSelect: notifier.selectTemplate,
            ),
            PersonalTemplateHeaderBar(
              template: selected,
              onSchedule: () => _scheduleTemplate(
                context,
                ref,
                selected,
                state.templates,
              ),
              onReset: () => notifier.resetTemplate(selected.id),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  for (final item in selected.items)
                    TemplateItemStepperTile(
                      item: item,
                      quantity: state.quantityFor(selected.id, item),
                      onIncrement: () =>
                          notifier.stepItem(selected.id, item, item.step),
                      onDecrement: () =>
                          notifier.stepItem(selected.id, item, -item.step),
                      onSetQuantity: (val) =>
                          notifier.setItemQuantity(selected.id, item.id, val),
                    ),
                  if (manualItems.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                      child: Text(
                        'รายการเพิ่มเอง (เฉพาะรอบนี้)',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ),
                    for (final mItem in manualItems)
                      ManualOrderItemTile(
                        item: mItem,
                        onIncrement: () => notifier.setManualItemQuantity(
                          selected.id,
                          mItem.id,
                          stepQuantity(mItem.quantity, 1),
                        ),
                        onDecrement: () => notifier.setManualItemQuantity(
                          selected.id,
                          mItem.id,
                          stepQuantity(mItem.quantity, -1),
                        ),
                        onSetQuantity: (val) => notifier.setManualItemQuantity(
                          selected.id,
                          mItem.id,
                          val,
                        ),
                        onRemove: () =>
                            notifier.removeManualItem(selected.id, mItem.id),
                      ),
                  ],
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _addManualItem(context, notifier, selected.id),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('เพิ่มรายการเอง (เฉพาะรอบนี้)'),
                  ),
                ],
              ),
            ),
            PersonalOrderActionBar(
              enabled: orderText != null,
              onCopy: () => _copyOrderText(context, orderText),
              onShare: () => _shareOrderText(selected, orderText),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addManualItem(
    BuildContext context,
    PersonalTemplatesNotifier notifier,
    String templateId,
  ) async {
    final result = await showAddManualItemDialog(context);
    if (result == null) return;
    await notifier.addManualItem(
      templateId: templateId,
      name: result.name,
      quantity: result.quantity,
      unit: result.unit,
    );
  }

  Future<void> _scheduleTemplate(
    BuildContext context,
    WidgetRef ref,
    PersonalTemplate template,
    List<PersonalTemplate> templates,
  ) async {
    final result = await showTaskEditorSheet(
      context,
      defaultDate: DateTime.now(),
      templates: templates,
      initialTemplateId: template.id,
      defaultTitle: '${template.name} (${template.code})',
    );
    if (result == null) return;
    final granted = await ref.read(tasksProvider.notifier).saveTask(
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
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            granted
                ? 'ตั้งตารางสั่งซื้อสำหรับ ${template.code} แล้ว'
                : 'ตั้งตารางแล้ว แต่ยังไม่ได้อนุญาตการแจ้งเตือนในเครื่อง',
          ),
        ),
      );
  }

  Future<void> _markActiveTaskDone(
    BuildContext context,
    WidgetRef ref,
    TaskItem task,
  ) async {
    final previousStatus = task.status;
    await ref.read(tasksProvider.notifier).setStatus(task, TaskStatus.completed);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Text('ปิดงาน "${task.title}" แล้ว'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () =>
                ref.read(tasksProvider.notifier).setStatus(task, previousStatus),
          ),
        ),
      );
  }

  Future<void> _copyOrderText(BuildContext context, String? text) async {
    if (text == null) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('คัดลอกข้อความสั่งรายการแล้ว'),
        ),
      );
  }

  Future<void> _shareOrderText(PersonalTemplate template, String? text) async {
    if (text == null) return;
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: '${template.name} (${template.code})',
      ),
    );
  }
}
