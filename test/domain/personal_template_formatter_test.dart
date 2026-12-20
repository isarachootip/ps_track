import 'package:flutter_test/flutter_test.dart';
import 'package:ps_track/domain/logic/personal_template_formatter.dart';
import 'package:ps_track/domain/models/personal_template.dart';

void main() {
  final sampleTemplate = PersonalTemplate(
    id: 'tpl-1',
    code: 'Raw1',
    name: 'สั่งวัตถุดิบ',
    category: 'สั่งวัตถุดิบ',
    description: 'ชุดหลัก',
    updatedAt: DateTime(2026, 12, 19, 9, 0),
    items: const [
      PersonalTemplateItem(
        id: 'item-1',
        sortOrder: 0,
        name: 'ปลาดอลลี่',
        defaultQty: 4,
        unit: 'กิโล',
        step: 1,
      ),
      PersonalTemplateItem(
        id: 'item-2',
        sortOrder: 1,
        name: 'กุ้งขาว',
        defaultQty: 2,
        unit: 'กิโล',
        step: 0.5,
      ),
    ],
  );

  test('stepQuantity clamps at zero and avoids float drift', () {
    expect(stepQuantity(4, 1), 5);
    expect(stepQuantity(0.1, 0.2), 0.3);
    expect(stepQuantity(0.5, -1), 0);
    expect(stepQuantity(0, -1), 0);
  });

  test('formatQuantity drops trailing .0 for integers', () {
    expect(formatQuantity(4.0), '4');
    expect(formatQuantity(1.5), '1.5');
    expect(formatQuantity(0), '0');
  });

  test('formatTemplateOrderText omits zero items and formats header', () {
    final text = formatTemplateOrderText(
      sampleTemplate,
      {'item-1': 5, 'item-2': 0},
      now: DateTime(2026, 12, 19),
    );
    expect(text, 'สั่งวัตถุดิบ (Raw1) - 19/12/2026\n- ปลาดอลลี่ 5 กิโล');
  });

  test('formatTemplateOrderText returns null when all items are zero', () {
    final text = formatTemplateOrderText(
      sampleTemplate,
      {'item-1': 0, 'item-2': 0},
      now: DateTime(2026, 12, 19),
    );
    expect(text, isNull);
  });

  test('formatTemplateOrderText appends manual items with or without unit', () {
    final text = formatTemplateOrderText(
      sampleTemplate,
      {'item-1': 0, 'item-2': 0},
      now: DateTime(2026, 12, 19),
      manualItems: const [
        ManualOrderItem(
          id: 'm1',
          name: 'ต้นหอม',
          quantity: 2,
          unit: 'กำ',
          sortOrder: 0,
        ),
        ManualOrderItem(
          id: 'm2',
          name: 'น้ำแข็ง',
          quantity: 1.5,
          unit: '',
          sortOrder: 1,
        ),
        ManualOrderItem(
          id: 'm3',
          name: 'ไม่เอา',
          quantity: 0,
          unit: 'ถุง',
          sortOrder: 2,
        ),
      ],
    );
    expect(
      text,
      'สั่งวัตถุดิบ (Raw1) - 19/12/2026\n- ต้นหอม 2 กำ\n- น้ำแข็ง 1.5',
    );
  });
}
