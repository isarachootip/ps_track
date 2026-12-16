import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';
import 'package:ps_track/presentation/theme/note_colors.dart';
import 'package:ps_track/presentation/widgets/linkified_text.dart';

class NoteEditorResult {
  const NoteEditorResult({
    required this.title,
    required this.content,
    required this.isPinned,
    required this.colorIndex,
  });

  final String title;
  final String content;
  final bool isPinned;
  final int colorIndex;
}

Future<NoteEditorResult?> showNoteEditorSheet(
  BuildContext context, {
  NoteItem? initialNote,
}) {
  return showAdaptiveSheetOrDialog<NoteEditorResult>(
    context,
    builder: (_) => _NoteEditorSheet(initialNote: initialNote),
  );
}

class _NoteEditorSheet extends StatefulWidget {
  const _NoteEditorSheet({this.initialNote});

  final NoteItem? initialNote;

  @override
  State<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends State<_NoteEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  bool _isPinned = false;
  int _colorIndex = 0;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialNote?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.initialNote?.content ?? '');
    _isPinned = widget.initialNote?.isPinned ?? false;
    _colorIndex = NoteColorPalette.normalizeIndex(
      widget.initialNote?.colorIndex ?? 0,
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final selectedPastel = NoteColorPalette.of(_colorIndex);

    return Container(
      decoration: BoxDecoration(
        color: selectedPastel.background(theme.brightness),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
                    widget.initialNote == null ? 'จดโน้ตใหม่' : 'แก้ไขโน้ต',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: _isPinned ? 'เลิกปักหมุด' : 'ปักหมุด',
                  icon: Icon(
                    _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    color: _isPinned ? selectedPastel.accent : null,
                  ),
                  onPressed: () => setState(() => _isPinned = !_isPinned),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _NoteColorPickerRow(
              selectedIndex: _colorIndex,
              onSelected: (index) => setState(() => _colorIndex = index),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              autofocus: widget.initialNote == null,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'หัวข้อ (ถ้ามี)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contentCtrl,
              maxLines: 6,
              minLines: 3,
              decoration: const InputDecoration(hintText: 'จดอะไรก็ได้ที่นี่...'),
            ),
            DetectedLinksWrap(controller: _contentCtrl),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submit,
              child: const Text('บันทึกโน้ต'),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();
    if (title.isEmpty && content.isEmpty) {
      setState(() => _errorText = 'กรุณากรอกหัวข้อหรือเนื้อหาโน้ต');
      return;
    }
    Navigator.of(context).pop(
      NoteEditorResult(
        title: title,
        content: content,
        isPinned: _isPinned,
        colorIndex: _colorIndex,
      ),
    );
  }
}

class _NoteColorPickerRow extends StatelessWidget {
  const _NoteColorPickerRow({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var i = 0; i < NoteColorPalette.values.length; i++) ...[
          _buildSwatch(context, theme, i),
          if (i < NoteColorPalette.values.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }

  Widget _buildSwatch(BuildContext context, ThemeData theme, int index) {
    final pastel = NoteColorPalette.values[index];
    final isSelected = index == selectedIndex;
    return Semantics(
      label: pastel.name,
      selected: isSelected,
      button: true,
      child: Tooltip(
        message: pastel.name,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => onSelected(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: pastel.swatch,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.onSurface
                    : pastel.accent.withValues(alpha: 0.45),
                width: isSelected ? 2.5 : 1.2,
              ),
            ),
            child: isSelected
                ? Icon(
                    Icons.check,
                    size: 16,
                    color: theme.colorScheme.onSurface,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
