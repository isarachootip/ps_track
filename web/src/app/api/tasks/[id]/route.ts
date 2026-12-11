import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/data/prisma';
import { taskRecordToWire } from '@/lib/data/sync-repo';
import { AppError } from '@/lib/domain/errors';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import { updateTaskWebSchema } from '@/lib/domain/sync-schemas';
import { requireAuth } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

interface RouteContext {
  params: Promise<{ id: string }>;
}

export async function PATCH(
  request: NextRequest,
  context: RouteContext,
): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const { id } = await context.params;
    const body = await parseJsonBody(request, updateTaskWebSchema);

    const existing = await prisma.task.findFirst({
      where: { id, userId: user.id, deletedAt: null },
    });
    if (!existing) {
      throw new AppError(404, 'ไม่พบงานที่ต้องการแก้ไข');
    }

    const now = new Date();
    const nextStatus = body.status ?? existing.status;
    const closed = isClosedStatus(nextStatus);

    const updated = await prisma.task.update({
      where: { id: existing.id },
      data: {
        title: body.title ?? existing.title,
        description: body.description !== undefined ? body.description : existing.description,
        scheduledDate:
          body.scheduledDate !== undefined ? body.scheduledDate : existing.scheduledDate,
        startMinutes:
          body.startMinutes !== undefined ? body.startMinutes : existing.startMinutes,
        endMinutes: body.endMinutes !== undefined ? body.endMinutes : existing.endMinutes,
        repeatRule: body.repeatRule ?? existing.repeatRule,
        status: nextStatus,
        isCompleted: closed,
        completedAt: closed ? (existing.completedAt ?? now) : null,
        updatedAt: now,
      },
    });

    return NextResponse.json({ task: taskRecordToWire(updated) });
  } catch (err) {
    return jsonError(err);
  }
}

export async function DELETE(
  request: NextRequest,
  context: RouteContext,
): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const { id } = await context.params;

    const existing = await prisma.task.findFirst({
      where: { id, userId: user.id, deletedAt: null },
    });
    if (!existing) {
      throw new AppError(404, 'ไม่พบงานที่ต้องการลบ');
    }

    const now = new Date();
    await prisma.task.update({
      where: { id: existing.id },
      data: { deletedAt: now, updatedAt: now },
    });

    return NextResponse.json({ ok: true });
  } catch (err) {
    return jsonError(err);
  }
}
