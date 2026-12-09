import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';

class NoteEditorResult {
  const NoteEditorResult({
    required this.title,
    required this.content,
    required this.isPinned,
  });

  final String title;
  final String content;
  final bool isPinned;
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
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialNote?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.initialNote?.content ?? '');
    _isPinned = widget.initialNote?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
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
                    widget.initialNote == null ? 'จดโน้ตใหม่' : 'แก้ไขโน้ต',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: _isPinned ? 'เลิกปักหมุด' : 'ปักหมุด',
                  icon: Icon(
                    _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    color: _isPinned
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  onPressed: () => setState(() => _isPinned = !_isPinned),
                ),
              ],
            ),
            const SizedBox(height: 10),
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
      NoteEditorResult(title: title, content: content, isPinned: _isPinned),
    );
  }
}
