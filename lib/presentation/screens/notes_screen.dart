import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/notes_notifier.dart';
import 'package:ps_track/presentation/theme/layout_breakpoints.dart';
import 'package:ps_track/presentation/widgets/note_card.dart';
import 'package:ps_track/presentation/widgets/note_editor_sheet.dart';

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(noteSearchQueryProvider).trim().toLowerCase();
    final notesAsync = ref.watch(notesProvider);
    final width = MediaQuery.sizeOf(context).width;
    final columns = LayoutBreakpoints.notesGridColumns(width);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'ค้นหาโน้ต...',
            ),
            onChanged: (value) =>
                ref.read(noteSearchQueryProvider.notifier).setQuery(value),
          ),
        ),
        Expanded(
          child: notesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('โหลดโน้ตไม่สำเร็จ: $err')),
            data: (notes) {
              final filtered = query.isEmpty
                  ? notes
                  : notes.where((n) {
                      return n.title.toLowerCase().contains(query) ||
                          n.content.toLowerCase().contains(query);
                    }).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    query.isEmpty
                        ? 'ยังไม่มีโน้ต กดปุ่ม + เพื่อเริ่มจดได้เลย'
                        : 'ไม่พบโน้ตที่ตรงกับ "$query"',
                  ),
                );
              }

              if (columns > 1) {
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 4,
                    mainAxisExtent: 170,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) =>
                      _buildCard(context, ref, filtered[index]),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                itemCount: filtered.length,
                itemBuilder: (context, index) =>
                    _buildCard(context, ref, filtered[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, WidgetRef ref, NoteItem note) {
    return NoteCard(
      note: note,
      onTap: () => _editNote(context, ref, note),
      onTogglePin: () => ref.read(notesProvider.notifier).togglePin(note),
      onDelete: () => _deleteWithUndo(context, ref, note),
    );
  }

  Future<void> _editNote(
    BuildContext context,
    WidgetRef ref,
    NoteItem note,
  ) async {
    final result = await showNoteEditorSheet(context, initialNote: note);
    if (result == null) return;
    await ref.read(notesProvider.notifier).saveNote(
          existing: note,
          title: result.title,
          content: result.content,
          isPinned: result.isPinned,
          colorIndex: result.colorIndex,
        );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    NoteItem note,
  ) async {
    await ref.read(notesProvider.notifier).deleteNote(note);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: const Text('ลบโน้ตแล้ว'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => ref.read(notesProvider.notifier).restoreNote(note),
          ),
        ),
      );
  }
}
