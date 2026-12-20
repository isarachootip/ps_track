import 'dart:convert';

import 'package:ps_track/data/db/app_database.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:sqflite/sqflite.dart';

class PersonalTemplateRepository {
  PersonalTemplateRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<PersonalTemplate>> getAllTemplates() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.personalTemplatesTable,
      orderBy: 'code ASC, name ASC',
    );
    return rows.map(_templateFromRow).toList();
  }

  Future<void> replaceAllTemplates(List<PersonalTemplate> templates) async {
    final db = await _appDatabase.database;
    final validTemplateIds = templates.map((t) => t.id).toSet();
    final validItemKeys = <String>{};
    for (final t in templates) {
      for (final item in t.items) {
        validItemKeys.add('${t.id}::${item.id}');
      }
    }

    await db.transaction((txn) async {
      await txn.delete(AppDatabase.personalTemplatesTable);
      for (final template in templates) {
        await txn.insert(
          AppDatabase.personalTemplatesTable,
          _templateToRow(template),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      final existingDrafts = await txn.query(
        AppDatabase.personalTemplateDraftsTable,
      );
      for (final row in existingDrafts) {
        final tplId = row['template_id']! as String;
        final itemId = row['item_id']! as String;
        if (!validTemplateIds.contains(tplId) ||
            !validItemKeys.contains('$tplId::$itemId')) {
          await txn.delete(
            AppDatabase.personalTemplateDraftsTable,
            where: 'template_id = ? AND item_id = ?',
            whereArgs: [tplId, itemId],
          );
        }
      }

      final existingManual = await txn.query(
        AppDatabase.personalTemplateManualItemsTable,
      );
      for (final row in existingManual) {
        final tplId = row['template_id']! as String;
        if (!validTemplateIds.contains(tplId)) {
          await txn.delete(
            AppDatabase.personalTemplateManualItemsTable,
            where: 'template_id = ?',
            whereArgs: [tplId],
          );
        }
      }
    });
  }

  Future<Map<String, Map<String, double>>> getAllDrafts() async {
    final db = await _appDatabase.database;
    final rows = await db.query(AppDatabase.personalTemplateDraftsTable);
    final result = <String, Map<String, double>>{};
    for (final row in rows) {
      final tplId = row['template_id']! as String;
      final itemId = row['item_id']! as String;
      final qty = (row['quantity']! as num).toDouble();
      result.putIfAbsent(tplId, () => <String, double>{})[itemId] = qty;
    }
    return result;
  }

  Future<void> saveDraftQuantity(
    String templateId,
    String itemId,
    double quantity,
  ) async {
    final db = await _appDatabase.database;
    await db.insert(
      AppDatabase.personalTemplateDraftsTable,
      <String, Object?>{
        'template_id': templateId,
        'item_id': itemId,
        'quantity': quantity < 0 ? 0.0 : quantity,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, List<ManualOrderItem>>> getAllManualItems() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.personalTemplateManualItemsTable,
      orderBy: 'sort_order ASC',
    );
    final result = <String, List<ManualOrderItem>>{};
    for (final row in rows) {
      final tplId = row['template_id']! as String;
      result.putIfAbsent(tplId, () => <ManualOrderItem>[]).add(
            ManualOrderItem(
              id: row['id']! as String,
              name: row['name']! as String,
              quantity: (row['quantity']! as num).toDouble(),
              unit: (row['unit'] as String?) ?? '',
              sortOrder: (row['sort_order'] as int?) ?? 0,
            ),
          );
    }
    return result;
  }

  Future<void> upsertManualItem(String templateId, ManualOrderItem item) async {
    final db = await _appDatabase.database;
    await db.insert(
      AppDatabase.personalTemplateManualItemsTable,
      <String, Object?>{
        'id': item.id,
        'template_id': templateId,
        'name': item.name.trim(),
        'quantity': item.quantity < 0 ? 0.0 : item.quantity,
        'unit': item.unit.trim(),
        'sort_order': item.sortOrder,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteManualItem(String id) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.personalTemplateManualItemsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearDraftForTemplate(String templateId) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(
        AppDatabase.personalTemplateDraftsTable,
        where: 'template_id = ?',
        whereArgs: [templateId],
      );
      await txn.delete(
        AppDatabase.personalTemplateManualItemsTable,
        where: 'template_id = ?',
        whereArgs: [templateId],
      );
    });
  }

  Future<void> clearAll() async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(AppDatabase.personalTemplatesTable);
      await txn.delete(AppDatabase.personalTemplateDraftsTable);
      await txn.delete(AppDatabase.personalTemplateManualItemsTable);
    });
  }

  static Map<String, Object?> _templateToRow(PersonalTemplate template) =>
      <String, Object?>{
        'id': template.id,
        'code': template.code,
        'name': template.name,
        'category': template.category,
        'description': template.description,
        'items_json': jsonEncode(template.items.map((i) => i.toJson()).toList()),
        'updated_at': template.updatedAt.toIso8601String(),
      };

  static PersonalTemplate _templateFromRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['items_json']! as String) as List<dynamic>;
    final items = decoded
        .map((e) => PersonalTemplateItem.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return PersonalTemplate(
      id: row['id']! as String,
      code: row['code']! as String,
      name: row['name']! as String,
      category: (row['category'] as String?) ?? '',
      description: row['description'] as String?,
      items: items,
      updatedAt: DateTime.parse(row['updated_at']! as String),
    );
  }
}
