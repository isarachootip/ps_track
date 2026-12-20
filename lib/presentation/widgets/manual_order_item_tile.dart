import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/personal_template_formatter.dart';
import 'package:ps_track/domain/models/personal_template.dart';

class ManualOrderItemTile extends StatelessWidget {
  const ManualOrderItemTile({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onSetQuantity,
    required this.onRemove,
  });

  final ManualOrderItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final ValueChanged<double> onSetQuantity;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isZero = item.quantity <= 0;

    return Opacity(
      opacity: isZero ? 0.45 : 1.0,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        color: scheme.secondaryContainer.withValues(alpha: 0.35),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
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
                    Text(
                      item.unit.isEmpty ? 'เพิ่มเอง' : 'เพิ่มเอง • ${item.unit}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'ลดจำนวน ${item.name}',
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: scheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: item.quantity > 0 ? onDecrement : null,
                icon: const Icon(Icons.keyboard_arrow_down),
              ),
              const SizedBox(width: 4),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _showEditDialog(context),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: scheme.primary),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    formatQuantity(item.quantity),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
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
              IconButton(
                tooltip: 'ลบ ${item.name}',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: scheme.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context) async {
    final controller =
        TextEditingController(text: formatQuantity(item.quantity));
    final parsed = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          item.unit.isEmpty ? item.name : '${item.name} (${item.unit})',
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'ระบุจำนวน',
            hintText: 'เช่น 2 หรือ 1.5',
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
