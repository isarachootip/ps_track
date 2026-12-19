import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ps_track/data/repositories/personal_template_repository.dart';
import 'package:ps_track/domain/logic/personal_template_formatter.dart';
import 'package:ps_track/domain/models/personal_template.dart';
import 'package:ps_track/presentation/providers/app_providers.dart';

class PersonalTemplatesState {
  const PersonalTemplatesState({
    required this.templates,
    required this.selectedTemplateId,
    required this.drafts,
  });

  final List<PersonalTemplate> templates;
  final String? selectedTemplateId;
  final Map<String, Map<String, double>> drafts;

  PersonalTemplate? get selectedTemplate {
    if (templates.isEmpty) return null;
    for (final t in templates) {
      if (t.id == selectedTemplateId) return t;
    }
    return templates.first;
  }

  Map<String, double> draftFor(String templateId) =>
      drafts[templateId] ?? const <String, double>{};

  double quantityFor(String templateId, PersonalTemplateItem item) =>
      draftFor(templateId)[item.id] ?? item.defaultQty;

  PersonalTemplatesState copyWith({
    List<PersonalTemplate>? templates,
    String? selectedTemplateId,
    Map<String, Map<String, double>>? drafts,
  }) {
    return PersonalTemplatesState(
      templates: templates ?? this.templates,
      selectedTemplateId: selectedTemplateId ?? this.selectedTemplateId,
      drafts: drafts ?? this.drafts,
    );
  }
}

class PersonalTemplatesNotifier extends AsyncNotifier<PersonalTemplatesState> {
  PersonalTemplateRepository get _repo =>
      ref.read(personalTemplateRepositoryProvider);

  @override
  Future<PersonalTemplatesState> build() async {
    final templates = await _repo.getAllTemplates();
    final drafts = await _repo.getAllDrafts();
    return PersonalTemplatesState(
      templates: templates,
      selectedTemplateId: templates.isNotEmpty ? templates.first.id : null,
      drafts: drafts,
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

  Future<void> resetTemplate(String templateId) async {
    final current = state.asData?.value;
    if (current == null) return;

    final updatedDrafts = <String, Map<String, double>>{
      for (final entry in current.drafts.entries)
        if (entry.key != templateId)
          entry.key: Map<String, double>.from(entry.value),
    };

    state = AsyncData(current.copyWith(drafts: updatedDrafts));
    await _repo.clearDraftForTemplate(templateId);
  }
}

final personalTemplatesProvider =
    AsyncNotifierProvider<PersonalTemplatesNotifier, PersonalTemplatesState>(
  PersonalTemplatesNotifier.new,
);
