import crypto from 'node:crypto';
import type { Prisma } from '@prisma/client';
import { AppError } from '@/lib/domain/errors';
import {
  computeNotificationId,
  generateRecurringDates,
  requiresEndDate,
} from '@/lib/domain/recurrence';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import type { RepeatRuleValue, TaskStatusValue } from '@/lib/domain/sync-schemas';

export interface BuildSeriesParams {
  userId: string;
  groupId: string;
  title: string;
  description: string | null;
  startDate: string;
  endDate: string | null;
  startMinutes: number | null;
  endMinutes: number | null;
  repeatRule: RepeatRuleValue;
  repeatWeekdays: number[];
  customDates: string[];
  reminderOffsetMinutes: number | null;
  personalTemplateId: string | null;
  status: TaskStatusValue;
  now: Date;
}

export function shouldBuildSeries(
  repeatRule: RepeatRuleValue,
  scheduledDate: string | null,
  repeatEndDate: string | null,
  customDates: string[],
): boolean {
  if (repeatRule === 'custom_dates') return customDates.length > 0;
  return requiresEndDate(repeatRule) && Boolean(scheduledDate) && Boolean(repeatEndDate);
}

export function buildSeriesRows(params: BuildSeriesParams): Prisma.TaskCreateManyInput[] {
  const cleanWeekdays = Array.from(
    new Set(params.repeatWeekdays.filter((d) => d >= 1 && d <= 7)),
  ).sort((a, b) => a - b);

  const dates = generateRecurringDates({
    startDate: params.startDate,
    endDate: params.endDate,
    repeatRule: params.repeatRule,
    weekdays: cleanWeekdays,
    customDates: params.customDates,
  });

  if (dates.length === 0) {
    throw new AppError(400, 'ไม่พบวันที่ตรงกับเงื่อนไขการทำซ้ำที่เลือก');
  }

  const effectiveEnd =
    params.repeatRule === 'custom_dates' ? dates[dates.length - 1] ?? null : params.endDate;
  const closed = isClosedStatus(params.status);
  const weekdaysStr = cleanWeekdays.length > 0 ? cleanWeekdays.join(',') : null;

  return dates.map((iso) => {
    const id = crypto.randomUUID();
    return {
      id,
      userId: params.userId,
      title: params.title,
      description: params.description,
      scheduledDate: iso,
      startMinutes: params.startMinutes,
      endMinutes: params.endMinutes,
      repeatRule: params.repeatRule,
      repeatEndDate: effectiveEnd,
      repeatWeekdays: weekdaysStr,
      recurrenceGroupId: params.groupId,
      personalTemplateId: params.personalTemplateId,
      reminderOffsetMinutes: params.reminderOffsetMinutes,
      notificationId: computeNotificationId(id),
      status: params.status,
      isCompleted: closed,
      completedAt: closed ? params.now : null,
      createdAt: params.now,
      updatedAt: params.now,
    };
  });
}
