import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/repositories/personal_template_repository.dart';
import 'package:ps_track/domain/logic/personal_template_formatter.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class PersonalTemplatesState {
  const PersonalTemplatesState({
    required this.templates,
    required this.selectedTemplateId,
    required this.drafts,
    this.manualItems = const <String, List<ManualOrderItem>>{},
  });

  final List<PersonalTemplate> templates;
  final String? selectedTemplateId;
  final Map<String, Map<String, double>> drafts;
  final Map<String, List<ManualOrderItem>> manualItems;

  PersonalTemplate? get selectedTemplate {
    if (templates.isEmpty) return null;
    for (final t in templates) {
      if (t.id == selectedTemplateId) return t;
    }
    return templates.first;
  }

  Map<String, double> draftFor(String templateId) =>
      drafts[templateId] ?? const <String, double>{};

  List<ManualOrderItem> manualItemsFor(String templateId) =>
      manualItems[templateId] ?? const <ManualOrderItem>[];

  double quantityFor(String templateId, PersonalTemplateItem item) =>
      draftFor(templateId)[item.id] ?? item.defaultQty;

  PersonalTemplatesState copyWith({
    List<PersonalTemplate>? templates,
    String? selectedTemplateId,
    Map<String, Map<String, double>>? drafts,
    Map<String, List<ManualOrderItem>>? manualItems,
  }) {
    return PersonalTemplatesState(
      templates: templates ?? this.templates,
      selectedTemplateId: selectedTemplateId ?? this.selectedTemplateId,
      drafts: drafts ?? this.drafts,
      manualItems: manualItems ?? this.manualItems,
    );
  }
}

class PersonalTemplatesNotifier extends AsyncNotifier<PersonalTemplatesState> {
  static const _uuid = Uuid();

  PersonalTemplateRepository get _repo =>
      ref.read(personalTemplateRepositoryProvider);

  @override
  Future<PersonalTemplatesState> build() async {
    final templates = await _repo.getAllTemplates();
    final drafts = await _repo.getAllDrafts();
    final manualItems = await _repo.getAllManualItems();
    return PersonalTemplatesState(
      templates: templates,
      selectedTemplateId: templates.isNotEmpty ? templates.first.id : null,
      drafts: drafts,
      manualItems: manualItems,
    );
  }

  void selectTemplate(String templateId) {
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(selectedTemplateId: templateId));
  }

  Future<void> stepItem(
    String templateId,
    PersonalTemplateItem item,
    double delta,
  ) async {
    final current = state.asData?.value;
    if (current == null) return;
    final currentQty = current.quantityFor(templateId, item);
    final nextQty = stepQuantity(currentQty, delta);
    await setItemQuantity(templateId, item.id, nextQty);
  }

  Future<void> setItemQuantity(
    String templateId,
    String itemId,
    double quantity,
  ) async {
    final current = state.asData?.value;
    if (current == null) return;
    final clamped = stepQuantity(quantity, 0);

    final updatedDrafts = <String, Map<String, double>>{
      for (final entry in current.drafts.entries)
        entry.key: Map<String, double>.from(entry.value),
    };
    updatedDrafts.putIfAbsent(templateId, () => <String, double>{})[itemId] =
        clamped;

    state = AsyncData(current.copyWith(drafts: updatedDrafts));
    await _repo.saveDraftQuantity(templateId, itemId, clamped);
  }

  Future<void> addManualItem({
    required String templateId,
    required String name,
    required double quantity,
    String unit = '',
  }) async {
    final current = state.asData?.value;
    if (current == null) return;
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;

    final existing = List<ManualOrderItem>.from(current.manualItemsFor(templateId));
    final nextOrder = existing.isEmpty
        ? 0
        : existing.map((e) => e.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
    final item = ManualOrderItem(
      id: _uuid.v4(),
      name: trimmedName,
      quantity: stepQuantity(quantity, 0),
      unit: unit.trim(),
      sortOrder: nextOrder,
    );
    existing.add(item);

    final updatedMap = _cloneManualMap(current.manualItems);
    updatedMap[templateId] = existing;
    state = AsyncData(current.copyWith(manualItems: updatedMap));
    await _repo.upsertManualItem(templateId, item);
  }

  Future<void> setManualItemQuantity(
    String templateId,
    String itemId,
    double quantity,
  ) async {
    final current = state.asData?.value;
    if (current == null) return;
    final clamped = stepQuantity(quantity, 0);
    final list = current.manualItemsFor(templateId);
    ManualOrderItem? updatedItem;
    final nextList = list.map((e) {
      if (e.id == itemId) {
        updatedItem = e.copyWith(quantity: clamped);
        return updatedItem!;
      }
      return e;
    }).toList();
    if (updatedItem == null) return;

    final updatedMap = _cloneManualMap(current.manualItems);
    updatedMap[templateId] = nextList;
    state = AsyncData(current.copyWith(manualItems: updatedMap));
    await _repo.upsertManualItem(templateId, updatedItem!);
  }

  Future<void> removeManualItem(String templateId, String itemId) async {
    final current = state.asData?.value;
    if (current == null) return;
    final nextList = current
        .manualItemsFor(templateId)
        .where((e) => e.id != itemId)
        .toList();
    final updatedMap = _cloneManualMap(current.manualItems);
    updatedMap[templateId] = nextList;
    state = AsyncData(current.copyWith(manualItems: updatedMap));
    await _repo.deleteManualItem(itemId);
  }

  Future<void> resetTemplate(String templateId) async {
    final current = state.asData?.value;
    if (current == null) return;

    final updatedDrafts = <String, Map<String, double>>{
      for (final entry in current.drafts.entries)
        if (entry.key != templateId)
          entry.key: Map<String, double>.from(entry.value),
    };
    final updatedManual = _cloneManualMap(current.manualItems)
      ..remove(templateId);

    state = AsyncData(
      current.copyWith(drafts: updatedDrafts, manualItems: updatedManual),
    );
    await _repo.clearDraftForTemplate(templateId);
  }

  static Map<String, List<ManualOrderItem>> _cloneManualMap(
    Map<String, List<ManualOrderItem>> source,
  ) {
    return <String, List<ManualOrderItem>>{
      for (final entry in source.entries)
        entry.key: List<ManualOrderItem>.from(entry.value),
    };
  }
}

final personalTemplatesProvider =
    AsyncNotifierProvider<PersonalTemplatesNotifier, PersonalTemplatesState>(
  PersonalTemplatesNotifier.new,
);
