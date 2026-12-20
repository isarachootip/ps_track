import { describe, expect, it } from 'vitest';
import {
  formatQuantity,
  formatTemplateOrderText,
  stepQuantity,
} from '@/lib/domain/personal-template-format';
import {
  createTemplateSchema,
  type WirePersonalTemplate,
} from '@/lib/domain/personal-template-schemas';

const sampleTemplate: WirePersonalTemplate = {
  id: 'tpl-1',
  code: 'Raw1',
  name: 'สั่งวัตถุดิบ',
  category: 'สั่งวัตถุดิบ',
  description: 'วัตถุดิบประจำวัน',
  updatedAt: '2026-12-19T02:00:00.000Z',
  items: [
    {
      id: 'item-1',
      sortOrder: 0,
      name: 'ปลาดอลลี่',
      defaultQty: 4,
      unit: 'กิโล',
      step: 1,
    },
    {
      id: 'item-2',
      sortOrder: 1,
      name: 'กุ้งขาว',
      defaultQty: 2,
      unit: 'กิโล',
      step: 0.5,
    },
  ],
};

describe('personal-template-format', () => {
  it('increments and decrements without going below zero or drifting floats', () => {
    expect(stepQuantity(4, 1)).toBe(5);
    expect(stepQuantity(0.1, 0.2)).toBe(0.3);
    expect(stepQuantity(0.5, -1)).toBe(0);
    expect(stepQuantity(0, -1)).toBe(0);
  });

  it('formats integer and decimal quantities cleanly', () => {
    expect(formatQuantity(4)).toBe('4');
    expect(formatQuantity(4.0)).toBe('4');
    expect(formatQuantity(1.5)).toBe('1.5');
    expect(formatQuantity(2.25)).toBe('2.25');
  });

  it('formats order text skipping zero-quantity items', () => {
    const text = formatTemplateOrderText(
      sampleTemplate,
      { 'item-1': 5, 'item-2': 0 },
      new Date(2026, 11, 19),
    );
    expect(text).toBe('สั่งวัตถุดิบ (Raw1) - 19/12/2026\n- ปลาดอลลี่ 5 กิโล');
  });

  it('returns null when every item has zero quantity', () => {
    const text = formatTemplateOrderText(
      sampleTemplate,
      { 'item-1': 0, 'item-2': 0 },
      new Date(2026, 11, 19),
    );
    expect(text).toBeNull();
  });

  it('appends manual items with or without unit and skips zero quantities', () => {
    const text = formatTemplateOrderText(
      sampleTemplate,
      { 'item-1': 0, 'item-2': 0 },
      new Date(2026, 11, 19),
      [
        { id: 'm1', name: 'ต้นหอม', quantity: 2, unit: 'กำ' },
        { id: 'm2', name: 'น้ำแข็ง', quantity: 1.5, unit: '' },
        { id: 'm3', name: 'ไม่เอา', quantity: 0, unit: 'ถุง' },
      ],
    );
    expect(text).toBe(
      'สั่งวัตถุดิบ (Raw1) - 19/12/2026\n- ต้นหอม 2 กำ\n- น้ำแข็ง 1.5',
    );
  });

  it('validates createTemplateSchema and normalizes assigned emails', () => {
    const parsed = createTemplateSchema.parse({
      code: ' Raw1 ',
      name: ' สั่งวัตถุดิบ ',
      items: [{ name: 'ปลาดอลลี่', defaultQty: 4, unit: 'กิโล' }],
      assignedEmails: [' User@Gmail.com ', 'user@gmail.com'],
    });
    expect(parsed.code).toBe('Raw1');
    expect(parsed.name).toBe('สั่งวัตถุดิบ');
    expect(parsed.assignedEmails).toEqual(['user@gmail.com']);
    expect(parsed.items[0]?.step).toBe(1);
  });
});
