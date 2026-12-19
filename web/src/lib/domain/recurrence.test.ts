import { describe, expect, it } from 'vitest';
import {
  computeNotificationId,
  generateRecurringDates,
  parseWeekdaysString,
  validateTaskScheduleInput,
} from '@/lib/domain/recurrence';

describe('recurrence date generation', () => {
  it('returns single date when repeatRule is none', () => {
    expect(
      generateRecurringDates({
        startDate: '2026-12-20',
        repeatRule: 'none',
      }),
    ).toEqual(['2026-12-20']);
  });

  it('generates every Sunday for Sunday-night Monday-prep orders via weekly_days', () => {
    // 2026-12-20 is Sunday (ISO weekday 7)
    const dates = generateRecurringDates({
      startDate: '2026-12-19',
      endDate: '2027-01-11',
      repeatRule: 'weekly_days',
      weekdays: [7],
    });
    expect(dates).toEqual([
      '2026-12-20',
      '2026-12-27',
      '2027-01-03',
      '2027-01-10',
    ]);
  });

  it('generates weekly dates inclusive of endDate', () => {
    expect(
      generateRecurringDates({
        startDate: '2026-12-20',
        endDate: '2027-01-10',
        repeatRule: 'weekly',
      }),
    ).toEqual(['2026-12-20', '2026-12-27', '2027-01-03', '2027-01-10']);
  });

  it('clamps monthly dates on shorter months like Feb', () => {
    expect(
      generateRecurringDates({
        startDate: '2026-01-31',
        endDate: '2026-04-30',
        repeatRule: 'monthly',
      }),
    ).toEqual(['2026-01-31', '2026-02-28', '2026-03-31', '2026-04-30']);
  });

  it('deduplicates and sorts custom_dates', () => {
    expect(
      generateRecurringDates({
        startDate: '2026-12-20',
        repeatRule: 'custom_dates',
        customDates: ['2026-12-25', '2026-12-20', '2026-12-25'],
      }),
    ).toEqual(['2026-12-20', '2026-12-25']);
  });
});

describe('recurrence validation and helpers', () => {
  it('validates schedule constraints cleanly', () => {
    expect(
      validateTaskScheduleInput({
        scheduledDate: '2026-12-20',
        startMinutes: 1200,
        endMinutes: 1140,
        repeatRule: 'none',
      }),
    ).toBe('เวลาสิ้นสุดต้องมากกว่าเวลาเริ่มต้น');

    expect(
      validateTaskScheduleInput({
        scheduledDate: '2026-12-20',
        repeatRule: 'weekly',
        repeatEndDate: null,
      }),
    ).toBe('กรุณาระบุวันสิ้นสุดการทำซ้ำ');

    expect(
      validateTaskScheduleInput({
        scheduledDate: '2026-12-20',
        repeatRule: 'weekly_days',
        repeatEndDate: '2027-01-10',
        repeatWeekdays: [],
      }),
    ).toBe('กรุณาเลือกอย่างน้อย 1 วันในสัปดาห์');

    expect(
      validateTaskScheduleInput({
        scheduledDate: '2026-12-20',
        startMinutes: null,
        repeatRule: 'none',
        reminderOffsetMinutes: 0,
      }),
    ).toBe('กรุณาระบุวันและเวลาเพื่อเปิดการแจ้งเตือน');

    expect(
      validateTaskScheduleInput({
        scheduledDate: '2026-12-20',
        startMinutes: 1200,
        repeatRule: 'weekly_days',
        repeatEndDate: '2027-01-10',
        repeatWeekdays: [7],
        reminderOffsetMinutes: 0,
      }),
    ).toBeNull();
  });

  it('parses weekday strings and computes positive 31-bit notification ids', () => {
    expect(parseWeekdaysString('7, 3, 7, 99, 1')).toEqual([1, 3, 7]);
    const id = computeNotificationId('550e8400-e29b-41d4-a716-446655440000');
    expect(id).toBeGreaterThan(0);
    expect(id).toBeLessThanOrEqual(0x7fffffff);
  });
});
