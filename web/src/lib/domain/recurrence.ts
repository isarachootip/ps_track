import type { RepeatRuleValue } from '@/lib/domain/sync-schemas';

const MAX_OCCURRENCES = 365;

export function requiresEndDate(rule: RepeatRuleValue): boolean {
  return (
    rule === 'daily' ||
    rule === 'weekly' ||
    rule === 'weekly_days' ||
    rule === 'monthly'
  );
}

function parseIsoUtcDate(iso: string): Date {
  const parts = iso.split('-').map(Number);
  const y = parts[0] ?? 1970;
  const m = parts[1] ?? 1;
  const d = parts[2] ?? 1;
  return new Date(Date.UTC(y, m - 1, d));
}

function formatUtcIsoDate(date: Date): string {
  const y = date.getUTCFullYear().toString().padStart(4, '0');
  const m = (date.getUTCMonth() + 1).toString().padStart(2, '0');
  const d = date.getUTCDate().toString().padStart(2, '0');
  return `${y}-${m}-${d}`;
}

/** ISO weekday: 1=Mon .. 7=Sun (matches Dart DateTime.weekday). */
export function getIsoWeekday(isoDate: string): number {
  const day = parseIsoUtcDate(isoDate).getUTCDay();
  return day === 0 ? 7 : day;
}

export function addDaysIso(isoDate: string, days: number): string {
  const dt = parseIsoUtcDate(isoDate);
  dt.setUTCDate(dt.getUTCDate() + days);
  return formatUtcIsoDate(dt);
}

export function parseWeekdaysString(raw: string | null | undefined): number[] {
  if (!raw) return [];
  const nums = raw
    .split(',')
    .map((s) => Number(s.trim()))
    .filter((n) => Number.isInteger(n) && n >= 1 && n <= 7);
  return Array.from(new Set(nums)).sort((a, b) => a - b);
}

function calculateNextMonthly(current: Date, anchorDay: number): Date {
  const targetMonthIndex = current.getUTCMonth() + 1;
  const targetYear = current.getUTCFullYear() + Math.floor(targetMonthIndex / 12);
  const targetMonth = targetMonthIndex % 12;
  const lastDay = new Date(Date.UTC(targetYear, targetMonth + 1, 0)).getUTCDate();
  const clamped = Math.min(anchorDay, lastDay);
  return new Date(Date.UTC(targetYear, targetMonth, clamped));
}

export function generateRecurringDates(input: {
  startDate: string;
  endDate?: string | null;
  repeatRule: RepeatRuleValue;
  weekdays?: number[];
  customDates?: string[];
  maxCount?: number;
}): string[] {
  const limit = input.maxCount ?? MAX_OCCURRENCES;
  if (input.repeatRule === 'none') {
    return [input.startDate];
  }

  if (input.repeatRule === 'custom_dates') {
    const unique = Array.from(new Set(input.customDates ?? [])).sort((a, b) =>
      a.localeCompare(b),
    );
    return unique.slice(0, limit);
  }

  if (!input.endDate) return [];
  if (input.endDate < input.startDate) return [];

  const start = parseIsoUtcDate(input.startDate);
  const end = parseIsoUtcDate(input.endDate);

  if (input.repeatRule === 'weekly_days') {
    const allowed = new Set(
      (input.weekdays ?? []).filter((d) => Number.isInteger(d) && d >= 1 && d <= 7),
    );
    if (allowed.size === 0) return [];
    const results: string[] = [];
    const cursor = new Date(start.getTime());
    while (cursor <= end && results.length < limit) {
      const iso = formatUtcIsoDate(cursor);
      if (allowed.has(getIsoWeekday(iso))) {
        results.push(iso);
      }
      cursor.setUTCDate(cursor.getUTCDate() + 1);
    }
    return results;
  }

  const results: string[] = [input.startDate];
  const anchorDay = start.getUTCDate();
  let cursor = new Date(start.getTime());

  while (results.length < limit) {
    if (input.repeatRule === 'daily') {
      cursor = new Date(cursor.getTime());
      cursor.setUTCDate(cursor.getUTCDate() + 1);
    } else if (input.repeatRule === 'weekly') {
      cursor = new Date(cursor.getTime());
      cursor.setUTCDate(cursor.getUTCDate() + 7);
    } else if (input.repeatRule === 'monthly') {
      cursor = calculateNextMonthly(cursor, anchorDay);
    } else {
      break;
    }
    if (cursor > end) break;
    results.push(formatUtcIsoDate(cursor));
  }

  return results;
}

export function validateTaskScheduleInput(input: {
  scheduledDate?: string | null;
  startMinutes?: number | null;
  endMinutes?: number | null;
  repeatRule: RepeatRuleValue;
  repeatEndDate?: string | null;
  repeatWeekdays?: number[];
  customDates?: string[];
  reminderOffsetMinutes?: number | null;
}): string | null {
  if (input.endMinutes != null) {
    if (input.startMinutes == null) {
      return 'กรุณาระบุเวลาเริ่มต้นก่อนกำหนดเวลาสิ้นสุด';
    }
    if (input.endMinutes <= input.startMinutes) {
      return 'เวลาสิ้นสุดต้องมากกว่าเวลาเริ่มต้น';
    }
  }

  if (input.repeatRule !== 'none' && input.repeatRule !== 'custom_dates' && !input.scheduledDate) {
    return 'กรุณาระบุวันเริ่มต้นสำหรับงานทำซ้ำ';
  }

  if (requiresEndDate(input.repeatRule)) {
    if (!input.repeatEndDate) {
      return 'กรุณาระบุวันสิ้นสุดการทำซ้ำ';
    }
    if (input.scheduledDate && input.repeatEndDate < input.scheduledDate) {
      return 'วันสิ้นสุดการทำซ้ำต้องไม่ก่อนวันเริ่มต้น';
    }
  }

  if (input.repeatRule === 'weekly_days' && (input.repeatWeekdays?.length ?? 0) === 0) {
    return 'กรุณาเลือกอย่างน้อย 1 วันในสัปดาห์';
  }

  if (input.repeatRule === 'custom_dates' && (input.customDates?.length ?? 0) === 0) {
    return 'กรุณาเลือกอย่างน้อย 1 วันที่';
  }

  if (input.reminderOffsetMinutes != null) {
    const hasDate = Boolean(input.scheduledDate) || (input.customDates?.length ?? 0) > 0;
    if (!hasDate || input.startMinutes == null) {
      return 'กรุณาระบุวันและเวลาเพื่อเปิดการแจ้งเตือน';
    }
  }

  return null;
}

export function computeNotificationId(id: string): number {
  let hash = 0;
  for (let i = 0; i < id.length; i += 1) {
    hash = (hash * 31 + id.charCodeAt(i)) | 0;
  }
  const positive = hash & 0x7fffffff;
  return positive === 0 ? 1 : positive;
}
