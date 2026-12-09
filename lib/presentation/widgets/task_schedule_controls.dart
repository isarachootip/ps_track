import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';

class TaskEditorResult {
  const TaskEditorResult({
    required this.title,
    this.description,
    this.scheduledDate,
    this.startMinutes,
    this.endMinutes,
    required this.repeatRule,
    this.reminderOffsetMinutes,
  });

  final String title;
  final String? description;
  final DateTime? scheduledDate;
  final int? startMinutes;
  final int? endMinutes;
  final RepeatRule repeatRule;
  final int? reminderOffsetMinutes;
}

class TaskScheduleControls extends StatelessWidget {
  const TaskScheduleControls({
    super.key,
    required this.scheduledDate,
    required this.startMinutes,
    required this.endMinutes,
    required this.repeatRule,
    required this.reminderOffset,
    required this.onPickDate,
    required this.onPickStartTime,
    required this.onPickEndTime,
    required this.onClearSchedule,
    required this.onRepeatChanged,
    required this.onReminderChanged,
  });

  final DateTime? scheduledDate;
  final int? startMinutes;
  final int? endMinutes;
  final RepeatRule repeatRule;
  final int? reminderOffset;
  final VoidCallback onPickDate;
  final VoidCallback onPickStartTime;
  final VoidCallback onPickEndTime;
  final VoidCallback onClearSchedule;
  final ValueChanged<RepeatRule> onRepeatChanged;
  final ValueChanged<int?> onReminderChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.calendar_today, size: 16),
              label: Text(
                scheduledDate == null
                    ? 'เลือกวันที่'
                    : DateFormat('d MMM yyyy').format(scheduledDate!),
              ),
              onPressed: onPickDate,
            ),
            ActionChip(
              avatar: const Icon(Icons.access_time, size: 16),
              label: Text(
                startMinutes == null
                    ? 'เวลาเริ่ม'
                    : formatMinutesOfDay(startMinutes!),
              ),
              onPressed: onPickStartTime,
            ),
            if (startMinutes != null)
              ActionChip(
                avatar: const Icon(Icons.timelapse, size: 16),
                label: Text(
                  endMinutes == null
                      ? 'เวลาจบ'
                      : formatMinutesOfDay(endMinutes!),
                ),
                onPressed: onPickEndTime,
              ),
            if (scheduledDate != null)
              IconButton(
                tooltip: 'ล้างวันและเวลา',
                icon: const Icon(Icons.clear, size: 18),
                onPressed: onClearSchedule,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<RepeatRule>(
                initialValue: repeatRule,
                decoration: const InputDecoration(labelText: 'ทำซ้ำ'),
                items: RepeatRule.values
                    .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                    .toList(),
                onChanged: (val) => onRepeatChanged(val ?? RepeatRule.none),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int?>(
                initialValue: reminderOffset,
                decoration: const InputDecoration(labelText: 'แจ้งเตือน'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('ไม่แจ้งเตือน')),
                  DropdownMenuItem(value: 0, child: Text('ตรงเวลา')),
                  DropdownMenuItem(value: 15, child: Text('ก่อน 15 นาที')),
                  DropdownMenuItem(value: 60, child: Text('ก่อน 1 ชม.')),
                ],
                onChanged: onReminderChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
