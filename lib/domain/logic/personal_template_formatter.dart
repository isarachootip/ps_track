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

String? formatTemplateOrderText(
  PersonalTemplate template,
  Map<String, double> draftQuantities, {
  DateTime? now,
}) {
  final lines = <String>[];
  for (final item in template.items) {
    final qty = draftQuantities[item.id] ?? item.defaultQty;
    if (!qty.isFinite || qty <= 0) continue;
    lines.add('- ${item.name} ${formatQuantity(qty)} ${item.unit}');
  }

  if (lines.isEmpty) return null;

  final dateStr = _formatNumericDate(now ?? DateTime.now());
  final header = '${template.name} (${template.code}) - $dateStr';
  return [header, ...lines].join('\n');
}
