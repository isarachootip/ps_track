import { describe, expect, it } from 'vitest';
import {
  formatMinutesLabel,
  formatTimeRange,
  getLocalIsoDate,
  minutesToTimeInput,
  timeInputToMinutes,
} from '@/lib/domain/date-format';

describe('date-format domain helpers', () => {
  it('formats local date as YYYY-MM-DD without UTC shift', () => {
    const earlyMorningLocal = new Date(2026, 3, 5, 0, 30, 0);
    expect(getLocalIsoDate(earlyMorningLocal)).toBe('2026-04-05');

    const lateNightLocal = new Date(2026, 11, 31, 23, 59, 0);
    expect(getLocalIsoDate(lateNightLocal)).toBe('2026-12-31');
  });

  it('formats minutes label and falls back to all-day text', () => {
    expect(formatMinutesLabel(null)).toBe('ตลอดวัน');
    expect(formatMinutesLabel(undefined)).toBe('ตลอดวัน');
    expect(formatMinutesLabel(0)).toBe('00:00');
    expect(formatMinutesLabel(545)).toBe('09:05');
    expect(formatMinutesLabel(1439)).toBe('23:59');
  });

  it('formats optional time ranges', () => {
    expect(formatTimeRange(null, null)).toBeNull();
    expect(formatTimeRange(540, null)).toBe('09:00');
    expect(formatTimeRange(540, 630)).toBe('09:00 - 10:30');
  });

  it('converts between minutes and HTML time input strings', () => {
    expect(minutesToTimeInput(null)).toBe('');
    expect(minutesToTimeInput(485)).toBe('08:05');
    expect(timeInputToMinutes('')).toBeNull();
    expect(timeInputToMinutes('08:05')).toBe(485);
    expect(timeInputToMinutes('invalid')).toBeNull();
    expect(timeInputToMinutes('25:00')).toBeNull();
    expect(timeInputToMinutes('10:60')).toBeNull();
  });
});
