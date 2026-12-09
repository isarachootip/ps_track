import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';

class LayoutBreakpoints {
  const LayoutBreakpoints._();

  static const double expandedWidth = 600;
  static const double maxTaskListWidth = 720;
  static const double maxDialogWidth = 520;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expandedWidth;

  static int notesGridColumns(double width) {
    if (width >= 960) return 3;
    if (width >= expandedWidth) return 2;
    return 1;
  }
}

/// Shows a modal bottom sheet on compact phone screens, and a centered
/// constrained dialog on tablets / wide landscape screens.
Future<T?> showAdaptiveSheetOrDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  if (LayoutBreakpoints.isExpanded(context)) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: LayoutBreakpoints.maxDialogWidth,
          ),
          child: builder(ctx),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: builder,
  );
}

Future<RecurrenceEditScope?> showRecurrenceScopeDialog(
  BuildContext context, {
  required String actionTitle,
}) {
  return showDialog<RecurrenceEditScope>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(actionTitle),
      content: const Text('รายการนี้เป็นงานทำซ้ำ ต้องการดำเนินการแบบใด?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('ยกเลิก'),
        ),
        OutlinedButton(
          onPressed: () =>
              Navigator.of(ctx).pop(RecurrenceEditScope.singleOnly),
          child: Text(RecurrenceEditScope.singleOnly.label),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(ctx).pop(RecurrenceEditScope.thisAndFollowing),
          child: Text(RecurrenceEditScope.thisAndFollowing.label),
        ),
      ],
    ),
  );
}
