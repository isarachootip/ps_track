import crypto from 'node:crypto';
import type { Task } from '@prisma/client';
import { prisma } from '@/lib/data/prisma';
import { taskRecordToWire } from '@/lib/data/sync-repo';
import { buildSeriesRows, shouldBuildSeries } from '@/lib/data/task-series-builder';
import { AppError } from '@/lib/domain/errors';
import {
  computeNotificationId,
  parseWeekdaysString,
  validateTaskScheduleInput,
} from '@/lib/domain/recurrence';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import type {
  CreateTaskWebInput,
  RecurrenceEditScopeValue,
  RepeatRuleValue,
  TaskStatusValue,
  UpdateTaskWebInput,
  WireTask,
} from '@/lib/domain/sync-schemas';

function isStatusOnlyPatch(body: UpdateTaskWebInput): boolean {
  return (
    body.status !== undefined &&
    body.title === undefined &&
    body.description === undefined &&
    body.scheduledDate === undefined &&
    body.startMinutes === undefined &&
    body.endMinutes === undefined &&
    body.repeatRule === undefined &&
    body.repeatEndDate === undefined &&
    body.repeatWeekdays === undefined &&
    body.customDates === undefined &&
    body.reminderOffsetMinutes === undefined &&
    body.personalTemplateId === undefined
  );
}

function mergeTaskFields(existing: Task, body: UpdateTaskWebInput) {
  const scheduledDate =
    body.scheduledDate !== undefined ? body.scheduledDate : existing.scheduledDate;
  return {
    title: body.title ?? existing.title,
    description: body.description !== undefined ? body.description : existing.description,
    scheduledDate,
    startMinutes: body.startMinutes !== undefined ? body.startMinutes : existing.startMinutes,
    endMinutes: body.endMinutes !== undefined ? body.endMinutes : existing.endMinutes,
    repeatRule: (body.repeatRule ?? existing.repeatRule) as RepeatRuleValue,
    repeatEndDate:
      body.repeatEndDate !== undefined ? body.repeatEndDate : existing.repeatEndDate,
    repeatWeekdays:
      body.repeatWeekdays !== undefined
        ? body.repeatWeekdays
        : parseWeekdaysString(existing.repeatWeekdays),
    customDates: body.customDates ?? (scheduledDate ? [scheduledDate] : []),
    reminderOffsetMinutes:
      body.reminderOffsetMinutes !== undefined
        ? body.reminderOffsetMinutes
        : existing.reminderOffsetMinutes,
    personalTemplateId:
      body.personalTemplateId !== undefined
        ? body.personalTemplateId
        : existing.personalTemplateId,
    status: (body.status ?? existing.status) as TaskStatusValue,
  };
}

export async function createWebTasks(
  userId: string,
  body: CreateTaskWebInput,
): Promise<WireTask[]> {
  const validationError = validateTaskScheduleInput({
    scheduledDate: body.scheduledDate ?? null,
    startMinutes: body.startMinutes ?? null,
    endMinutes: body.endMinutes ?? null,
    repeatRule: body.repeatRule,
    repeatEndDate: body.repeatEndDate ?? null,
    repeatWeekdays: body.repeatWeekdays,
    customDates: body.customDates,
    reminderOffsetMinutes: body.reminderOffsetMinutes ?? null,
  });
  if (validationError) throw new AppError(400, validationError);

  const now = new Date();
  const scheduledDate = body.scheduledDate ?? null;
  const repeatEndDate = body.repeatEndDate ?? null;

  if (shouldBuildSeries(body.repeatRule, scheduledDate, repeatEndDate, body.customDates)) {
    const rows = buildSeriesRows({
      userId,
      groupId: crypto.randomUUID(),
      title: body.title,
      description: body.description ?? null,
      startDate: scheduledDate ?? body.customDates[0] ?? '',
      endDate: repeatEndDate,
      startMinutes: body.startMinutes ?? null,
      endMinutes: body.endMinutes ?? null,
      repeatRule: body.repeatRule,
      repeatWeekdays: body.repeatWeekdays,
      customDates: body.customDates,
      reminderOffsetMinutes: body.reminderOffsetMinutes ?? null,
      personalTemplateId: body.personalTemplateId ?? null,
      status: body.status,
      now,
    });
    const created = await prisma.$transaction(async (tx) => {
      await tx.task.createMany({ data: rows });
      return tx.task.findMany({
        where: { id: { in: rows.map((r) => r.id) } },
        orderBy: { scheduledDate: 'asc' },
      });
    });
    return created.map(taskRecordToWire);
  }

  const id = crypto.randomUUID();
  const closed = isClosedStatus(body.status);
  const created = await prisma.task.create({
    data: {
      id,
      userId,
      title: body.title,
      description: body.description ?? null,
      scheduledDate,
      startMinutes: body.startMinutes ?? null,
      endMinutes: body.endMinutes ?? null,
      repeatRule: 'none',
      personalTemplateId: body.personalTemplateId ?? null,
      reminderOffsetMinutes: body.reminderOffsetMinutes ?? null,
      notificationId: computeNotificationId(id),
      status: body.status,
      isCompleted: closed,
      completedAt: closed ? now : null,
      createdAt: now,
      updatedAt: now,
    },
  });
  return [taskRecordToWire(created)];
}

export async function updateWebTask(
  userId: string,
  id: string,
  body: UpdateTaskWebInput,
): Promise<WireTask[]> {
  const existing = await prisma.task.findFirst({ where: { id, userId, deletedAt: null } });
  if (!existing) throw new AppError(404, 'ไม่พบงานที่ต้องการแก้ไข');

  const now = new Date();
  if (isStatusOnlyPatch(body)) {
    const nextStatus = body.status ?? (existing.status as TaskStatusValue);
    const closed = isClosedStatus(nextStatus);
    const updated = await prisma.task.update({
      where: { id: existing.id },
      data: {
        status: nextStatus,
        isCompleted: closed,
        completedAt: closed ? (existing.completedAt ?? now) : null,
        updatedAt: now,
      },
    });
    return [taskRecordToWire(updated)];
  }

  const next = mergeTaskFields(existing, body);
  const validationError = validateTaskScheduleInput(next);
  if (validationError) throw new AppError(400, validationError);

  const isSeries = Boolean(existing.recurrenceGroupId);
  const needsSeries =
    shouldBuildSeries(next.repeatRule, next.scheduledDate, next.repeatEndDate, next.customDates) &&
    (!isSeries || body.editScope === 'this_and_following');

  if (needsSeries) {
    const rows = buildSeriesRows({
      userId,
      groupId: existing.recurrenceGroupId ?? crypto.randomUUID(),
      title: next.title,
      description: next.description ?? null,
      startDate: next.scheduledDate ?? next.customDates[0] ?? '',
      endDate: next.repeatEndDate ?? null,
      startMinutes: next.startMinutes ?? null,
      endMinutes: next.endMinutes ?? null,
      repeatRule: next.repeatRule,
      repeatWeekdays: next.repeatWeekdays,
      customDates: next.customDates,
      reminderOffsetMinutes: next.reminderOffsetMinutes ?? null,
      personalTemplateId: next.personalTemplateId ?? null,
      status: next.status,
      now,
    });
    const created = await prisma.$transaction(async (tx) => {
      if (isSeries && existing.scheduledDate && body.editScope === 'this_and_following') {
        await tx.task.updateMany({
          where: {
            userId,
            recurrenceGroupId: existing.recurrenceGroupId,
            scheduledDate: { gte: existing.scheduledDate },
            deletedAt: null,
          },
          data: { deletedAt: now, updatedAt: now },
        });
      } else {
        await tx.task.update({ where: { id: existing.id }, data: { deletedAt: now, updatedAt: now } });
      }
      await tx.task.createMany({ data: rows });
      return tx.task.findMany({
        where: { id: { in: rows.map((r) => r.id) } },
        orderBy: { scheduledDate: 'asc' },
      });
    });
    return created.map(taskRecordToWire);
  }

  const closed = isClosedStatus(next.status);
  const singleData = {
    title: next.title,
    description: next.description ?? null,
    scheduledDate: next.scheduledDate ?? null,
    startMinutes: next.startMinutes ?? null,
    endMinutes: next.endMinutes ?? null,
    repeatRule: isSeries ? 'none' : next.repeatRule,
    repeatEndDate: isSeries ? null : (next.repeatEndDate ?? null),
    repeatWeekdays: isSeries ? null : (next.repeatWeekdays.length ? next.repeatWeekdays.join(',') : null),
    recurrenceGroupId: isSeries ? null : existing.recurrenceGroupId,
    personalTemplateId: next.personalTemplateId ?? null,
    reminderOffsetMinutes: next.reminderOffsetMinutes ?? null,
    status: next.status,
    isCompleted: closed,
    completedAt: closed ? (existing.completedAt ?? now) : null,
    updatedAt: now,
  };

  if (isSeries && existing.scheduledDate && body.editScope === 'this_and_following') {
    const updated = await prisma.$transaction(async (tx) => {
      await tx.task.updateMany({
        where: {
          userId,
          recurrenceGroupId: existing.recurrenceGroupId,
          scheduledDate: { gte: existing.scheduledDate! },
          id: { not: existing.id },
          deletedAt: null,
        },
        data: { deletedAt: now, updatedAt: now },
      });
      return tx.task.update({ where: { id: existing.id }, data: singleData });
    });
    return [taskRecordToWire(updated)];
  }

  const updated = await prisma.task.update({ where: { id: existing.id }, data: singleData });
  return [taskRecordToWire(updated)];
}

export async function deleteWebTask(
  userId: string,
  id: string,
  scope: RecurrenceEditScopeValue = 'single_only',
): Promise<number> {
  const existing = await prisma.task.findFirst({ where: { id, userId, deletedAt: null } });
  if (!existing) throw new AppError(404, 'ไม่พบงานที่ต้องการลบ');

  const now = new Date();
  if (scope === 'this_and_following' && existing.recurrenceGroupId && existing.scheduledDate) {
    const res = await prisma.task.updateMany({
      where: {
        userId,
        recurrenceGroupId: existing.recurrenceGroupId,
        scheduledDate: { gte: existing.scheduledDate },
        deletedAt: null,
      },
      data: { deletedAt: now, updatedAt: now },
    });
    return res.count;
  }

  await prisma.task.update({ where: { id: existing.id }, data: { deletedAt: now, updatedAt: now } });
  return 1;
}
