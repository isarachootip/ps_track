import 'package:ps_track/domain/models/personal_template.dart';

double stepQuantity(double current, double delta) {
  final safeCurrent = current.isFinite ? current : 0.0;
  final safeDelta = delta.isFinite ? delta : 0.0;
  final next = safeCurrent + safeDelta;
  if (next <= 0) return 0;
  return (next * 1000).round() / 1000;
}

String formatQuantity(double value) {
  if (!value.isFinite || value <= 0) return '0';
  final rounded = (value * 1000).round() / 1000;
  if (rounded == rounded.truncateToDouble()) {
    return rounded.toInt().toString();
  }
  return rounded.toString();
}

String _formatNumericDate(DateTime date) {
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  final yyyy = date.year.toString();
  return '$dd/$mm/$yyyy';
}

String _formatOrderLine(String name, double qty, String unit) {
  final trimmedName = name.trim();
  final trimmedUnit = unit.trim();
  final qtyStr = formatQuantity(qty);
  return trimmedUnit.isEmpty
      ? '- $trimmedName $qtyStr'
      : '- $trimmedName $qtyStr $trimmedUnit';
}

String? formatTemplateOrderText(
  PersonalTemplate template,
  Map<String, double> draftQuantities, {
  DateTime? now,
  List<ManualOrderItem> manualItems = const [],
}) {
  final lines = <String>[];
  for (final item in template.items) {
    final qty = draftQuantities[item.id] ?? item.defaultQty;
    if (!qty.isFinite || qty <= 0) continue;
    lines.add(_formatOrderLine(item.name, qty, item.unit));
  }

  for (final item in manualItems) {
    if (item.name.trim().isEmpty || !item.quantity.isFinite || item.quantity <= 0) {
      continue;
    }
    lines.add(_formatOrderLine(item.name, item.quantity, item.unit));
  }

  if (lines.isEmpty) return null;

  final dateStr = _formatNumericDate(now ?? DateTime.now());
  final header = '${template.name} (${template.code}) - $dateStr';
  return [header, ...lines].join('\n');
}
