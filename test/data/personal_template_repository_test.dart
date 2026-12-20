import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/data/repositories/personal_template_repository.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late PersonalTemplateRepository repo;

  setUp(() {
    appDb = AppDatabase(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    repo = PersonalTemplateRepository(appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  test('caches templates, preserves valid drafts, and prunes stale drafts',
      () async {
    final now = DateTime.utc(2026, 12, 19, 2, 0);
    final raw1 = PersonalTemplate(
      id: 'tpl-1',
      code: 'Raw1',
      name: 'สั่งวัตถุดิบ',
      category: 'สั่งวัตถุดิบ',
      updatedAt: now,
      items: const [
        PersonalTemplateItem(
          id: 'item-1',
          sortOrder: 0,
          name: 'ปลาดอลลี่',
          defaultQty: 4,
          unit: 'กิโล',
        ),
        PersonalTemplateItem(
          id: 'item-2',
          sortOrder: 1,
          name: 'กุ้งขาว',
          defaultQty: 2,
          unit: 'กิโล',
        ),
      ],
    );

    await repo.replaceAllTemplates([raw1]);
    await repo.saveDraftQuantity('tpl-1', 'item-1', 6);
    await repo.saveDraftQuantity('tpl-1', 'item-2', 3.5);

    final loaded = await repo.getAllTemplates();
    expect(loaded.length, 1);
    expect(loaded.first.code, 'Raw1');
    expect(loaded.first.items.map((i) => i.name), ['ปลาดอลลี่', 'กุ้งขาว']);

    // Server removes item-2 from Raw1; draft for item-1 stays, item-2 pruned.
    final raw1Updated = PersonalTemplate(
      id: 'tpl-1',
      code: 'Raw1',
      name: 'สั่งวัตถุดิบ',
      category: 'สั่งวัตถุดิบ',
      updatedAt: now,
      items: const [
        PersonalTemplateItem(
          id: 'item-1',
          sortOrder: 0,
          name: 'ปลาดอลลี่',
          defaultQty: 4,
          unit: 'กิโล',
        ),
      ],
    );
    await repo.replaceAllTemplates([raw1Updated]);

    final drafts = await repo.getAllDrafts();
    expect(drafts['tpl-1'], {'item-1': 6.0});

    await repo.clearDraftForTemplate('tpl-1');
    expect(await repo.getAllDrafts(), isEmpty);
  });

  test('persists, updates, deletes, and clears manual order items per template',
      () async {
    final now = DateTime.utc(2026, 12, 19, 2, 0);
    await repo.replaceAllTemplates([
      PersonalTemplate(
        id: 'tpl-1',
        code: 'Raw1',
        name: 'สั่งวัตถุดิบ',
        category: 'สั่งวัตถุดิบ',
        updatedAt: now,
        items: const [],
      ),
    ]);

    const item = ManualOrderItem(
      id: 'm-1',
      name: 'ต้นหอม',
      quantity: 2,
      unit: 'กำ',
      sortOrder: 0,
    );
    await repo.upsertManualItem('tpl-1', item);
    expect((await repo.getAllManualItems())['tpl-1'], [item]);

    await repo.upsertManualItem('tpl-1', item.copyWith(quantity: 3.5));
    expect((await repo.getAllManualItems())['tpl-1']?.single.quantity, 3.5);

    await repo.clearDraftForTemplate('tpl-1');
    expect(await repo.getAllManualItems(), isEmpty);
  });
}
