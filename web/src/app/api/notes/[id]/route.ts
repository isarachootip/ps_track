import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/data/prisma';
import { noteRecordToWire } from '@/lib/data/sync-repo';
import { AppError } from '@/lib/domain/errors';
import { updateNoteWebSchema } from '@/lib/domain/sync-schemas';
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
    const body = await parseJsonBody(request, updateNoteWebSchema);

    const existing = await prisma.note.findFirst({
      where: { id, userId: user.id, deletedAt: null },
    });
    if (!existing) {
      throw new AppError(404, 'ไม่พบโน้ตที่ต้องการแก้ไข');
    }

    const updated = await prisma.note.update({
      where: { id: existing.id },
      data: {
        title: body.title ?? existing.title,
        content: body.content ?? existing.content,
        isPinned: body.isPinned ?? existing.isPinned,
        colorIndex: body.colorIndex ?? existing.colorIndex,
        updatedAt: new Date(),
      },
    });

    return NextResponse.json({ note: noteRecordToWire(updated) });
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

    const existing = await prisma.note.findFirst({
      where: { id, userId: user.id, deletedAt: null },
    });
    if (!existing) {
      throw new AppError(404, 'ไม่พบโน้ตที่ต้องการลบ');
    }

    const now = new Date();
    await prisma.note.update({
      where: { id: existing.id },
      data: { deletedAt: now, updatedAt: now },
    });

    return NextResponse.json({ ok: true });
  } catch (err) {
    return jsonError(err);
  }
}
