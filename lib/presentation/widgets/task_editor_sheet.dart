import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/widgets/task_schedule_controls.dart';

export 'package:ps_track/presentation/widgets/task_schedule_controls.dart'
    show TaskEditorResult;

Future<TaskEditorResult?> showTaskEditorSheet(
  BuildContext context, {
  TaskItem? initialTask,
  DateTime? defaultDate,
}) {
  return showModalBottomSheet<TaskEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _TaskEditorSheet(
      initialTask: initialTask,
      defaultDate: defaultDate,
    ),
  );
}

class _TaskEditorSheet extends StatefulWidget {
  const _TaskEditorSheet({this.initialTask, this.defaultDate});

  final TaskItem? initialTask;
  final DateTime? defaultDate;

  @override
  State<_TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<_TaskEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  DateTime? _scheduledDate;
  int? _startMinutes;
  int? _endMinutes;
  RepeatRule _repeatRule = RepeatRule.none;
  int? _reminderOffset;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTask;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _scheduledDate = t?.scheduledDate ?? widget.defaultDate;
    _startMinutes = t?.startMinutes;
    _endMinutes = t?.endMinutes;
    _repeatRule = t?.repeatRule ?? RepeatRule.none;
    _reminderOffset = t?.reminderOffsetMinutes;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.initialTask == null ? 'เพิ่มงาน / ตารางเวลา' : 'แก้ไขงาน',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              autofocus: widget.initialTask == null,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'ชื่องานที่ต้องทำ...'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'รายละเอียดเพิ่มเติม (ถ้ามี)'),
            ),
            const SizedBox(height: 12),
            TaskScheduleControls(
              scheduledDate: _scheduledDate,
              startMinutes: _startMinutes,
              endMinutes: _endMinutes,
              repeatRule: _repeatRule,
              reminderOffset: _reminderOffset,
              onPickDate: _pickDate,
              onPickStartTime: _pickStartTime,
              onPickEndTime: _pickEndTime,
              onClearSchedule: () => setState(() {
                _scheduledDate = null;
                _startMinutes = null;
                _endMinutes = null;
                _reminderOffset = null;
              }),
              onRepeatChanged: (val) => setState(() => _repeatRule = val),
              onReminderChanged: (val) => setState(() => _reminderOffset = val),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submit,
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _scheduledDate = normalizeDate(picked));
  }

  Future<void> _pickStartTime() async {
    final initial = _startMinutes != null
        ? TimeOfDay(hour: _startMinutes! ~/ 60, minute: _startMinutes! % 60)
        : TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() {
        _scheduledDate ??= normalizeDate(DateTime.now());
        _startMinutes = picked.hour * 60 + picked.minute;
        if (_endMinutes != null && _endMinutes! <= _startMinutes!) {
          _endMinutes = null;
        }
      });
    }
  }

  Future<void> _pickEndTime() async {
    final start = _startMinutes ?? 540;
    final defaultEnd = (start + 60).clamp(1, 1439);
    final initial = _endMinutes != null
        ? TimeOfDay(hour: _endMinutes! ~/ 60, minute: _endMinutes! % 60)
        : TimeOfDay(hour: defaultEnd ~/ 60, minute: defaultEnd % 60);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() => _endMinutes = picked.hour * 60 + picked.minute);
    }
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'กรุณากรอกชื่องาน');
      return;
    }
    if (_endMinutes != null &&
        (_startMinutes == null || _endMinutes! <= _startMinutes!)) {
      setState(() => _errorText = 'เวลาสิ้นสุดต้องมากกว่าเวลาเริ่มต้น');
      return;
    }
    if (_reminderOffset != null &&
        (_scheduledDate == null || _startMinutes == null)) {
      setState(() => _errorText = 'กรุณาเลือกวันและเวลาเริ่มเพื่อเปิดแจ้งเตือน');
      return;
    }
    Navigator.of(context).pop(
      TaskEditorResult(
        title: title,
        description: _descCtrl.text.trim(),
        scheduledDate: _scheduledDate,
        startMinutes: _startMinutes,
        endMinutes: _endMinutes,
        repeatRule: _repeatRule,
        reminderOffsetMinutes: _reminderOffset,
      ),
    );
  }
}
