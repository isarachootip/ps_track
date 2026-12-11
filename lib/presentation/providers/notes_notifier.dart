import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:ps_track/presentation/providers/sync_notifier.dart';
import 'package:uuid/uuid.dart';

class NotesNotifier extends AsyncNotifier<List<NoteItem>> {
  static const _uuid = Uuid();

  NoteRepository get _repo => ref.read(noteRepositoryProvider);

  @override
  Future<List<NoteItem>> build() => _repo.getAllNotes();

  Future<void> saveNote({
    NoteItem? existing,
    required String title,
    required String content,
    bool? isPinned,
    int? colorIndex,
  }) async {
    final now = DateTime.now();
    final note = NoteItem(
      id: existing?.id ?? _uuid.v4(),
      title: title.trim(),
      content: content.trim(),
      isPinned: isPinned ?? existing?.isPinned ?? false,
      colorIndex: colorIndex ?? existing?.colorIndex ?? 0,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    final error = note.validate();
    if (error != null) {
      throw ArgumentError(error);
    }

    await _repo.upsertNote(note);
    await _reload();
  }

  Future<void> togglePin(NoteItem note) async {
    final updated = note.copyWith(
      isPinned: !note.isPinned,
      updatedAt: DateTime.now(),
    );
    await _repo.upsertNote(updated);
    await _reload();
  }

  Future<void> deleteNote(NoteItem note) async {
    final current = state.asData?.value ?? const <NoteItem>[];
    state = AsyncData(current.where((n) => n.id != note.id).toList());
    await _repo.deleteNote(note.id);
    _triggerSync();
  }

  Future<void> restoreNote(NoteItem note) async {
    await _repo.upsertNote(
      note.copyWith(clearDeletedAt: true, updatedAt: DateTime.now()),
    );
    await _reload();
  }

  Future<void> _reload() async {
    state = AsyncData(await _repo.getAllNotes());
    _triggerSync();
  }

  void _triggerSync() {
    Future.microtask(() => ref.read(syncProvider.notifier).syncNow(silent: true));
  }
}

final notesProvider =
    AsyncNotifierProvider<NotesNotifier, List<NoteItem>>(NotesNotifier.new);
