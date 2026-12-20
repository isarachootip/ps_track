class PersonalTemplateItem {
  const PersonalTemplateItem({
    required this.id,
    required this.sortOrder,
    required this.name,
    required this.defaultQty,
    required this.unit,
    this.step = 1,
  });

  final String id;
  final int sortOrder;
  final String name;
  final double defaultQty;
  final String unit;
  final double step;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'sortOrder': sortOrder,
        'name': name,
        'defaultQty': defaultQty,
        'unit': unit,
        'step': step,
      };

  static PersonalTemplateItem fromJson(Map<String, dynamic> json) {
    final rawQty = json['defaultQty'];
    final rawStep = json['step'];
    return PersonalTemplateItem(
      id: json['id'] as String,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      name: json['name'] as String,
      defaultQty: rawQty is num ? rawQty.toDouble() : 0,
      unit: (json['unit'] as String?) ?? '',
      step: rawStep is num && rawStep > 0 ? rawStep.toDouble() : 1,
    );
  }
}

class PersonalTemplate {
  const PersonalTemplate({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    this.description,
    required this.items,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final String category;
  final String? description;
  final List<PersonalTemplateItem> items;
  final DateTime updatedAt;
}

class ManualOrderItem {
  const ManualOrderItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.unit = '',
    required this.sortOrder,
  });

  final String id;
  final String name;
  final double quantity;
  final String unit;
  final int sortOrder;

  ManualOrderItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    int? sortOrder,
  }) {
    return ManualOrderItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ManualOrderItem &&
          other.id == id &&
          other.name == name &&
          other.quantity == quantity &&
          other.unit == unit &&
          other.sortOrder == sortOrder);

  @override
  int get hashCode => Object.hash(id, name, quantity, unit, sortOrder);
}
