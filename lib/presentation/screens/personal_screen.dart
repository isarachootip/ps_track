import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/personal_template_formatter.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/presentation/providers/personal_templates_notifier.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
import 'package:ps_track/presentation/widgets/personal_screen_sections.dart';
import 'package:ps_track/presentation/widgets/template_item_stepper_tile.dart';
import 'package:share_plus/share_plus.dart';

class PersonalScreen extends ConsumerWidget {
  const PersonalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(personalTemplatesProvider);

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
        final orderText = formatTemplateOrderText(selected, draft);
        final notifier = ref.read(personalTemplatesProvider.notifier);

        return Column(
          children: [
            PersonalTemplateSelectorBar(
              templates: state.templates,
              selectedId: selected.id,
              onSelect: notifier.selectTemplate,
            ),
            PersonalTemplateHeaderBar(
              template: selected,
              onReset: () => notifier.resetTemplate(selected.id),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: selected.items.length,
                itemBuilder: (context, index) {
                  final item = selected.items[index];
                  return TemplateItemStepperTile(
                    item: item,
                    quantity: state.quantityFor(selected.id, item),
                    onIncrement: () =>
                        notifier.stepItem(selected.id, item, item.step),
                    onDecrement: () =>
                        notifier.stepItem(selected.id, item, -item.step),
                    onSetQuantity: (val) =>
                        notifier.setItemQuantity(selected.id, item.id, val),
                  );
                },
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
