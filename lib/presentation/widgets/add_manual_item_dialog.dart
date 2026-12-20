import 'package:material_ui/material_ui.dart';

class AddManualItemResult {
  const AddManualItemResult({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  final String name;
  final double quantity;
  final String unit;
}

Future<AddManualItemResult?> showAddManualItemDialog(BuildContext context) {
  return showDialog<AddManualItemResult>(
    context: context,
    builder: (_) => const _AddManualItemDialog(),
  );
}

class _AddManualItemDialog extends StatefulWidget {
  const _AddManualItemDialog();

  @override
  State<_AddManualItemDialog> createState() => _AddManualItemDialogState();
}

class _AddManualItemDialogState extends State<_AddManualItemDialog> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _unitCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'กรุณากรอกชื่อวัตถุดิบ');
      return;
    }
    final parsedQty = double.tryParse(_qtyCtrl.text.trim());
    if (parsedQty == null || parsedQty <= 0) {
      setState(() => _errorText = 'จำนวนต้องมากกว่า 0');
      return;
    }
    Navigator.of(context).pop(
      AddManualItemResult(
        name: name,
        quantity: parsedQty,
        unit: _unitCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('เพิ่มรายการสั่งเอง'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'ชื่อรายการ *',
                hintText: 'เช่น ต้นหอม, น้ำแข็ง',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'จำนวน *'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _unitCtrl,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: 'หน่วย (ถ้ามี)',
                      hintText: 'กิโล / แพ็ค / ถุง',
                    ),
                  ),
                ),
              ],
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('เพิ่มรายการ'),
        ),
      ],
    );
  }
}
