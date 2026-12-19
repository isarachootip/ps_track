import type { Note, Task } from '@prisma/client';
import { prisma } from '@/lib/data/prisma';
import { listAssignedTemplatesForEmail } from '@/lib/data/personal-template-repo';
import type { WirePersonalTemplate } from '@/lib/domain/personal-template-schemas';
import type { WireNote, WireTask } from '@/lib/domain/sync-schemas';
import { isClosedStatus, shouldAcceptIncoming } from '@/lib/domain/sync-merge';

export function taskRecordToWire(row: Task): WireTask {
  return {
    id: row.id,
    title: row.title,
    description: row.description,
    scheduledDate: row.scheduledDate,
    startMinutes: row.startMinutes,
    endMinutes: row.endMinutes,
    repeatRule: row.repeatRule as WireTask['repeatRule'],
    repeatEndDate: row.repeatEndDate,
    repeatWeekdays: row.repeatWeekdays,
    recurrenceGroupId: row.recurrenceGroupId,
    personalTemplateId: row.personalTemplateId,
    reminderOffsetMinutes: row.reminderOffsetMinutes,
    notificationId: row.notificationId,
    status: row.status as WireTask['status'],
    isCompleted: row.isCompleted,
    completedAt: row.completedAt ? row.completedAt.toISOString() : null,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
    deletedAt: row.deletedAt ? row.deletedAt.toISOString() : null,
  };
}

export function noteRecordToWire(row: Note): WireNote {
  return {
    id: row.id,
    title: row.title,
    content: row.content,
    isPinned: row.isPinned,
    colorIndex: row.colorIndex,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
    deletedAt: row.deletedAt ? row.deletedAt.toISOString() : null,
  };
}

export async function applyDeltaSync(input: {
  userId: string;
  userEmail: string;
  lastSyncedAt: Date | null;
  tasks: WireTask[];
  notes: WireNote[];
}): Promise<{
  serverTime: Date;
  tasks: WireTask[];
  notes: WireNote[];
  personalTemplates: WirePersonalTemplate[];
}> {
  const serverTime = new Date();

  await prisma.$transaction(async (tx) => {
    for (const item of input.tasks) {
      const existing = await tx.task.findUnique({
        where: { id: item.id },
        select: { userId: true, updatedAt: true },
      });
      if (existing && existing.userId !== input.userId) continue;

      const incomingUpdatedAt = new Date(item.updatedAt);
      if (!shouldAcceptIncoming(existing?.updatedAt, incomingUpdatedAt)) continue;

      const data = {
        userId: input.userId,
        title: item.title,
        description: item.description ?? null,
        scheduledDate: item.scheduledDate ?? null,
        startMinutes: item.startMinutes ?? null,
        endMinutes: item.endMinutes ?? null,
        repeatRule: item.repeatRule,
        repeatEndDate: item.repeatEndDate ?? null,
        repeatWeekdays: item.repeatWeekdays ?? null,
        recurrenceGroupId: item.recurrenceGroupId ?? null,
        personalTemplateId: item.personalTemplateId ?? null,
        reminderOffsetMinutes: item.reminderOffsetMinutes ?? null,
        notificationId: item.notificationId,
        status: item.status,
        isCompleted: item.isCompleted || isClosedStatus(item.status),
        completedAt: item.completedAt ? new Date(item.completedAt) : null,
        createdAt: new Date(item.createdAt),
        updatedAt: incomingUpdatedAt,
        deletedAt: item.deletedAt ? new Date(item.deletedAt) : null,
      };

      await tx.task.upsert({
        where: { id: item.id },
        create: { id: item.id, ...data },
        update: data,
      });
    }

    for (const item of input.notes) {
      const existing = await tx.note.findUnique({
        where: { id: item.id },
        select: { userId: true, updatedAt: true },
      });
      if (existing && existing.userId !== input.userId) continue;

      const incomingUpdatedAt = new Date(item.updatedAt);
      if (!shouldAcceptIncoming(existing?.updatedAt, incomingUpdatedAt)) continue;

      const data = {
        userId: input.userId,
        title: item.title,
        content: item.content,
        isPinned: item.isPinned,
        colorIndex: item.colorIndex,
        createdAt: new Date(item.createdAt),
        updatedAt: incomingUpdatedAt,
        deletedAt: item.deletedAt ? new Date(item.deletedAt) : null,
      };

      await tx.note.upsert({
        where: { id: item.id },
        create: { id: item.id, ...data },
        update: data,
      });
    }
  });

  const whereSince = input.lastSyncedAt
    ? { userId: input.userId, updatedAt: { gt: input.lastSyncedAt } }
    : { userId: input.userId };

  const [tasks, notes, personalTemplates] = await Promise.all([
    prisma.task.findMany({ where: whereSince, orderBy: { updatedAt: 'asc' } }),
    prisma.note.findMany({ where: whereSince, orderBy: { updatedAt: 'asc' } }),
    listAssignedTemplatesForEmail(input.userEmail),
  ]);

  return {
    serverTime,
    tasks: tasks.map(taskRecordToWire),
    notes: notes.map(noteRecordToWire),
    personalTemplates,
  };
}

export async function listActiveTasks(userId: string): Promise<WireTask[]> {
  const rows = await prisma.task.findMany({
    where: { userId, deletedAt: null },
    orderBy: [{ scheduledDate: 'asc' }, { startMinutes: 'asc' }, { updatedAt: 'desc' }],
  });
  return rows.map(taskRecordToWire);
}

export async function listActiveNotes(userId: string): Promise<WireNote[]> {
  const rows = await prisma.note.findMany({
    where: { userId, deletedAt: null },
    orderBy: [{ isPinned: 'desc' }, { updatedAt: 'desc' }],
  });
  return rows.map(noteRecordToWire);
}
