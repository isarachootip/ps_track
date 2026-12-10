import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/note_repository.dart';
import 'package:ps_track/domain/models/note_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late NoteRepository repo;

  setUp(() {
    appDb = AppDatabase(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    repo = NoteRepository(appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('orders pinned notes first, then by updatedAt descending', () async {
    final t1 = DateTime.utc(2026, 12, 9, 8, 0);
    final t2 = DateTime.utc(2026, 12, 9, 9, 0);

    final olderPinned = NoteItem(
      id: 'n-1',
      title: 'Pinned',
      content: 'Important',
      isPinned: true,
      createdAt: t1,
      updatedAt: t1,
    );
    final newerUnpinned = NoteItem(
      id: 'n-2',
      title: 'Recent',
      content: 'Fresh thought',
      isPinned: false,
      createdAt: t2,
      updatedAt: t2,
    );

    await repo.upsertNote(newerUnpinned);
    await repo.upsertNote(olderPinned);

    final notes = await repo.getAllNotes();
    expect(notes.map((n) => n.id), ['n-1', 'n-2']);

    await repo.deleteNote('n-1');
    expect((await repo.getAllNotes()).map((n) => n.id), ['n-2']);
  });

  test('persists and updates note pastel colorIndex', () async {
    final now = DateTime.utc(2026, 12, 11, 4, 0);
    final note = NoteItem(
      id: 'n-color',
      title: 'Colorful',
      content: 'Mint note',
      colorIndex: 3,
      createdAt: now,
      updatedAt: now,
    );

    await repo.upsertNote(note);
    final loaded = (await repo.getAllNotes()).single;
    expect(loaded.colorIndex, 3);

    await repo.upsertNote(loaded.copyWith(colorIndex: 5));
    final updated = (await repo.getAllNotes()).single;
    expect(updated.colorIndex, 5);
  });
}
