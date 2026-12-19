import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/personal_template_formatter.dart';
import 'package:ps_track/domain/models/personal_template.dart';

class TemplateItemStepperTile extends StatelessWidget {
  const TemplateItemStepperTile({
    super.key,
    required this.item,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    required this.onSetQuantity,
  });

  final PersonalTemplateItem item;
  final double quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final ValueChanged<double> onSetQuantity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isZero = quantity <= 0;
    final isModified = (quantity - item.defaultQty).abs() > 0.0001;

    return Opacity(
      opacity: isZero ? 0.45 : 1.0,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isModified) ...[
                      const SizedBox(height: 2),
                      Text(
                        'ค่าเริ่มต้น ${formatQuantity(item.defaultQty)} ${item.unit}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'ลดจำนวน ${item.name}',
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: scheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: quantity > 0 ? onDecrement : null,
                icon: const Icon(Icons.keyboard_arrow_down),
              ),
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _showEditDialog(context),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isModified ? scheme.primary : scheme.outlineVariant,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    formatQuantity(quantity),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'เพิ่มจำนวน ${item.name}',
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: onIncrement,
                icon: const Icon(Icons.keyboard_arrow_up),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                child: Text(
                  item.unit,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context) async {
    final controller = TextEditingController(text: formatQuantity(quantity));
    final parsed = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${item.name} (${item.unit})'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'ระบุจำนวน',
            hintText: 'เช่น 4 หรือ 1.5',
          ),
          onSubmitted: (value) {
            final numVal = double.tryParse(value.trim());
            if (numVal != null && numVal >= 0) {
              Navigator.of(ctx).pop(numVal);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () {
              final numVal = double.tryParse(controller.text.trim());
              if (numVal != null && numVal >= 0) {
                Navigator.of(ctx).pop(numVal);
              }
            },
            child: const Text('ตกลง'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (parsed != null) {
      onSetQuantity(parsed);
    }
  }
}
