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
    this.repeatEndDate,
    this.repeatWeekdays = const [],
    this.customDates = const [],
    this.personalTemplateId,
    this.reminderOffsetMinutes,
  });

  final String title;
  final String? description;
  final DateTime? scheduledDate;
  final int? startMinutes;
  final int? endMinutes;
  final RepeatRule repeatRule;
  final DateTime? repeatEndDate;
  final List<int> repeatWeekdays;
  final List<DateTime> customDates;
  final String? personalTemplateId;
  final int? reminderOffsetMinutes;
}

class TaskScheduleControls extends StatelessWidget {
  const TaskScheduleControls({
    super.key,
    required this.scheduledDate,
    required this.startMinutes,
    required this.endMinutes,
    required this.repeatRule,
    required this.repeatEndDate,
    required this.repeatWeekdays,
    required this.customDates,
    required this.reminderOffset,
    required this.onPickDate,
    required this.onPickStartTime,
    required this.onPickEndTime,
    required this.onPickRepeatEndDate,
    required this.onToggleWeekday,
    required this.onPickCustomDates,
    required this.onClearSchedule,
    required this.onRepeatChanged,
    required this.onReminderChanged,
  });

  static const _weekdayLabels = {
    1: 'จ.',
    2: 'อ.',
    3: 'พ.',
    4: 'พฤ.',
    5: 'ศ.',
    6: 'ส.',
    7: 'อา.',
  };

  final DateTime? scheduledDate;
  final int? startMinutes;
  final int? endMinutes;
  final RepeatRule repeatRule;
  final DateTime? repeatEndDate;
  final List<int> repeatWeekdays;
  final List<DateTime> customDates;
  final int? reminderOffset;
  final VoidCallback onPickDate;
  final VoidCallback onPickStartTime;
  final VoidCallback onPickEndTime;
  final VoidCallback onPickRepeatEndDate;
  final ValueChanged<int> onToggleWeekday;
  final VoidCallback onPickCustomDates;
  final VoidCallback onClearSchedule;
  final ValueChanged<RepeatRule> onRepeatChanged;
  final ValueChanged<int?> onReminderChanged;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (repeatRule != RepeatRule.customDates)
              ActionChip(
                avatar: const Icon(Icons.calendar_today, size: 16),
                label: Text(
                  scheduledDate == null ? 'วันที่เริ่ม' : fmt.format(scheduledDate!),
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
                  endMinutes == null ? 'เวลาจบ' : formatMinutesOfDay(endMinutes!),
                ),
                onPressed: onPickEndTime,
              ),
            if (scheduledDate != null || customDates.isNotEmpty)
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
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'ทำซ้ำ'),
                items: RepeatRule.values
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (val) => onRepeatChanged(val ?? RepeatRule.none),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int?>(
                initialValue: reminderOffset,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'แจ้งเตือน'),
                items: const [
                  DropdownMenuItem(
                    value: null,
                    child: Text('ไม่แจ้งเตือน', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 0,
                    child: Text('ตรงเวลา', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 15,
                    child: Text('ก่อน 15 นาที', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 60,
                    child: Text('ก่อน 1 ชม.', overflow: TextOverflow.ellipsis),
                  ),
                ],
                onChanged: onReminderChanged,
              ),
            ),
          ],
        ),
        if (repeatRule == RepeatRule.weeklyDays) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _weekdayLabels.entries.map((entry) {
              final selected = repeatWeekdays.contains(entry.key);
              return FilterChip(
                label: Text(entry.value),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => onToggleWeekday(entry.key),
              );
            }).toList(),
          ),
        ],
        if (repeatRule.requiresEndDate) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onPickRepeatEndDate,
            icon: const Icon(Icons.event_repeat, size: 18),
            label: Text(
              repeatEndDate == null
                  ? 'เลือกวันสิ้นสุดการทำซ้ำ (จำเป็น)'
                  : 'ทำซ้ำถึงวันที่: ${fmt.format(repeatEndDate!)}',
            ),
          ),
        ],
        if (repeatRule == RepeatRule.customDates) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onPickCustomDates,
            icon: const Icon(Icons.date_range, size: 18),
            label: Text(
              customDates.isEmpty
                  ? 'จิ้มเลือกวันที่บนปฏิทิน (จำเป็น)'
                  : 'เลือกไว้ ${customDates.length} วัน (แตะเพื่อแก้ไข)',
            ),
          ),
        ],
      ],
    );
  }
}
