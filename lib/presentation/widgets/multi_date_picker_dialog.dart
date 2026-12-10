// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy_material;
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:table_calendar/table_calendar.dart' hide normalizeDate;

Future<List<DateTime>?> showMultiDatePickerDialog(
  BuildContext context, {
  required List<DateTime> initialDates,
}) {
  return showDialog<List<DateTime>>(
    context: context,
    builder: (_) => _MultiDatePickerDialog(initialDates: initialDates),
  );
}

class _MultiDatePickerDialog extends StatefulWidget {
  const _MultiDatePickerDialog({required this.initialDates});

  final List<DateTime> initialDates;

  @override
  State<_MultiDatePickerDialog> createState() => _MultiDatePickerDialogState();
}

class _MultiDatePickerDialogState extends State<_MultiDatePickerDialog> {
  late final Set<String> _selectedIso;
  late DateTime _focusedDay;

  @override
  void initState() {
    super.initState();
    _selectedIso = {
      for (final d in widget.initialDates) formatDateIso(normalizeDate(d)),
    };
    _focusedDay = widget.initialDates.isNotEmpty
        ? normalizeDate(widget.initialDates.first)
        : normalizeDate(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text('เลือกวันที่ (${_selectedIso.length} วัน)'),
      content: SizedBox(
        width: 340,
        child: legacy_material.Material(
          type: legacy_material.MaterialType.transparency,
          child: TableCalendar<void>(
            firstDay: DateTime(2020, 1, 1),
            lastDay: DateTime(2035, 12, 31),
            focusedDay: _focusedDay,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            selectedDayPredicate: (day) =>
                _selectedIso.contains(formatDateIso(normalizeDate(day))),
            onDaySelected: (selected, focused) {
              final key = formatDateIso(normalizeDate(selected));
              setState(() {
                _focusedDay = focused;
                if (_selectedIso.contains(key)) {
                  _selectedIso.remove(key);
                } else {
                  _selectedIso.add(key);
                }
              });
            },
            calendarStyle: CalendarStyle(
              selectedDecoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: scheme.secondaryContainer,
                shape: BoxShape.circle,
              ),
              todayTextStyle: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        if (_selectedIso.isNotEmpty)
          TextButton(
            onPressed: () => setState(_selectedIso.clear),
            child: const Text('ล้างทั้งหมด'),
          ),
        FilledButton(
          onPressed: () {
            final dates = _selectedIso
                .map(parseDateIso)
                .whereType<DateTime>()
                .toList()
              ..sort((a, b) => a.compareTo(b));
            Navigator.of(context).pop(dates);
          },
          child: const Text('ยืนยัน'),
        ),
      ],
    );
  }
}
