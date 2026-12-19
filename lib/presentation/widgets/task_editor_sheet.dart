import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/google_calendar_link.dart';
import 'package:ps_track/domain/logic/schedule_rules.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/domain/models/repeat_rule.dart';
import 'package:ps_track/domain/models/task_item.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';
import 'package:ps_track/presentation/widgets/linkified_text.dart';
import 'package:ps_track/presentation/widgets/multi_date_picker_dialog.dart';
import 'package:ps_track/presentation/widgets/task_schedule_controls.dart';
import 'package:ps_track/presentation/widgets/task_template_picker.dart';
import 'package:url_launcher/url_launcher.dart';

export 'package:ps_track/presentation/widgets/task_schedule_controls.dart'
    show TaskEditorResult;

Future<TaskEditorResult?> showTaskEditorSheet(
  BuildContext context, {
  TaskItem? initialTask,
  DateTime? defaultDate,
  List<PersonalTemplate> templates = const [],
  String? initialTemplateId,
  String? defaultTitle,
}) {
  return showAdaptiveSheetOrDialog<TaskEditorResult>(
    context,
    builder: (_) => _TaskEditorSheet(
      initialTask: initialTask,
      defaultDate: defaultDate,
      templates: templates,
      initialTemplateId: initialTemplateId,
      defaultTitle: defaultTitle,
    ),
  );
}

class _TaskEditorSheet extends StatefulWidget {
  const _TaskEditorSheet({
    this.initialTask,
    this.defaultDate,
    this.templates = const [],
    this.initialTemplateId,
    this.defaultTitle,
  });

  final TaskItem? initialTask;
  final DateTime? defaultDate;
  final List<PersonalTemplate> templates;
  final String? initialTemplateId;
  final String? defaultTitle;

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
  DateTime? _repeatEndDate;
  List<int> _repeatWeekdays = [];
  List<DateTime> _customDates = [];
  String? _personalTemplateId;
  int? _reminderOffset;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTask;
    _titleCtrl = TextEditingController(
      text: t?.title ?? widget.defaultTitle ?? '',
    );
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _scheduledDate = t?.scheduledDate ?? widget.defaultDate;
    _startMinutes = t?.startMinutes;
    _endMinutes = t?.endMinutes;
    _repeatRule = t?.repeatRule ?? RepeatRule.none;
    _repeatEndDate = t?.repeatEndDate;
    _repeatWeekdays = List<int>.from(t?.repeatWeekdays ?? const []);
    if (t?.repeatRule == RepeatRule.customDates && t?.scheduledDate != null) {
      _customDates = [normalizeDate(t!.scheduledDate!)];
    }
    _personalTemplateId = t?.personalTemplateId ?? widget.initialTemplateId;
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.initialTask == null ? 'เพิ่มงาน / ตารางเวลา' : 'แก้ไขงาน',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (widget.initialTask?.scheduledDate != null)
                  IconButton(
                    tooltip: 'เพิ่มลง Google Calendar',
                    icon: const Icon(Icons.event_available_outlined),
                    onPressed: () => launchUrl(
                      GoogleCalendarLink.buildUri(widget.initialTask!),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
              ],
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
            DetectedLinksWrap(controller: _descCtrl),
            const SizedBox(height: 12),
            TaskScheduleControls(
              scheduledDate: _scheduledDate,
              startMinutes: _startMinutes,
              endMinutes: _endMinutes,
              repeatRule: _repeatRule,
              repeatEndDate: _repeatEndDate,
              repeatWeekdays: _repeatWeekdays,
              customDates: _customDates,
              reminderOffset: _reminderOffset,
              onPickDate: _pickDate,
              onPickStartTime: _pickStartTime,
              onPickEndTime: _pickEndTime,
              onPickRepeatEndDate: _pickRepeatEndDate,
              onToggleWeekday: _toggleWeekday,
              onPickCustomDates: _pickCustomDates,
              onClearSchedule: () => setState(() {
                _scheduledDate = null;
                _startMinutes = null;
                _endMinutes = null;
                _repeatRule = RepeatRule.none;
                _repeatEndDate = null;
                _repeatWeekdays = [];
                _customDates = [];
                _reminderOffset = null;
              }),
              onRepeatChanged: _onRepeatChanged,
              onReminderChanged: (val) => setState(() => _reminderOffset = val),
            ),
            if (widget.templates.isNotEmpty ||
                (_personalTemplateId != null &&
                    _personalTemplateId!.isNotEmpty)) ...[
              const SizedBox(height: 10),
              TaskTemplatePicker(
                templates: widget.templates,
                selectedTemplateId: _personalTemplateId,
                onChanged: (nextId) {
                  setState(() => _personalTemplateId = nextId);
                  if (_titleCtrl.text.trim().isEmpty && nextId != null) {
                    for (final tpl in widget.templates) {
                      if (tpl.id == nextId) {
                        _titleCtrl.text = '${tpl.name} (${tpl.code})';
                        break;
                      }
                    }
                  }
                },
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: _submit, child: const Text('บันทึก')),
          ],
        ),
      ),
    );
  }

  void _onRepeatChanged(RepeatRule val) {
    setState(() {
      _repeatRule = val;
      if (val == RepeatRule.none) {
        _repeatEndDate = null;
        _repeatWeekdays = [];
        _customDates = [];
      } else if (val == RepeatRule.customDates) {
        _repeatEndDate = null;
        if (_customDates.isEmpty && _scheduledDate != null) {
          _customDates = [normalizeDate(_scheduledDate!)];
        }
      } else {
        _scheduledDate ??= normalizeDate(DateTime.now());
        _repeatEndDate ??= _scheduledDate!.add(const Duration(days: 6));
        if (val == RepeatRule.weeklyDays && _repeatWeekdays.isEmpty) {
          _repeatWeekdays = [_scheduledDate!.weekday];
        }
      }
    });
  }

  void _toggleWeekday(int weekday) {
    setState(() {
      if (_repeatWeekdays.contains(weekday)) {
        _repeatWeekdays = _repeatWeekdays.where((d) => d != weekday).toList();
      } else {
        _repeatWeekdays = [..._repeatWeekdays, weekday]..sort();
      }
    });
  }

  Future<void> _pickCustomDates() async {
    final picked = await showMultiDatePickerDialog(
      context,
      initialDates: _customDates,
    );
    if (picked != null) {
      setState(() {
        _customDates = picked;
        if (picked.isNotEmpty) _scheduledDate = picked.first;
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        _scheduledDate = normalizeDate(picked);
        if (_repeatEndDate != null && _repeatEndDate!.isBefore(_scheduledDate!)) {
          _repeatEndDate = _scheduledDate;
        }
      });
    }
  }

  Future<void> _pickRepeatEndDate() async {
    final start = _scheduledDate ?? normalizeDate(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: (_repeatEndDate != null && !_repeatEndDate!.isBefore(start))
          ? _repeatEndDate!
          : start.add(const Duration(days: 6)),
      firstDate: start,
      lastDate: DateTime(start.year + 2),
    );
    if (picked != null) {
      setState(() {
        _scheduledDate ??= start;
        _repeatEndDate = normalizeDate(picked);
      });
    }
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
    if (_repeatRule.requiresEndDate) {
      if (_scheduledDate == null || _repeatEndDate == null) {
        setState(() => _errorText = 'กรุณาระบุวันเริ่มต้นและวันสิ้นสุดการทำซ้ำ');
        return;
      }
      if (_repeatEndDate!.isBefore(_scheduledDate!)) {
        setState(() => _errorText = 'วันสิ้นสุดการทำซ้ำต้องไม่ก่อนวันเริ่มต้น');
        return;
      }
    }
    if (_repeatRule == RepeatRule.weeklyDays && _repeatWeekdays.isEmpty) {
      setState(() => _errorText = 'กรุณาเลือกอย่างน้อย 1 วันในสัปดาห์');
      return;
    }
    if (_repeatRule == RepeatRule.customDates && _customDates.isEmpty) {
      setState(() => _errorText = 'กรุณาจิ้มเลือกอย่างน้อย 1 วันที่บนปฏิทิน');
      return;
    }
    if (_reminderOffset != null &&
        ((_scheduledDate == null && _customDates.isEmpty) ||
            _startMinutes == null)) {
      setState(() => _errorText = 'กรุณาเลือกวันและเวลาเริ่มเพื่อเปิดแจ้งเตือน');
      return;
    }
    Navigator.of(context).pop(
      TaskEditorResult(
        title: title,
        description: _descCtrl.text.trim(),
        scheduledDate: _repeatRule == RepeatRule.customDates
            ? _customDates.first
            : _scheduledDate,
        startMinutes: _startMinutes,
        endMinutes: _endMinutes,
        repeatRule: _repeatRule,
        repeatEndDate: _repeatEndDate,
        repeatWeekdays: _repeatWeekdays,
        customDates: _customDates,
        personalTemplateId: _personalTemplateId,
        reminderOffsetMinutes: _reminderOffset,
      ),
    );
  }
}
