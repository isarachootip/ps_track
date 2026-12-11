import crypto from 'node:crypto';
import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/data/prisma';
import { listActiveTasks, taskRecordToWire } from '@/lib/data/sync-repo';
import { isClosedStatus } from '@/lib/domain/sync-merge';
import { createTaskWebSchema } from '@/lib/domain/sync-schemas';
import { requireAuth } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

export async function GET(request: NextRequest): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const tasks = await listActiveTasks(user.id);
    return NextResponse.json({ tasks });
  } catch (err) {
    return jsonError(err);
  }
}

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const body = await parseJsonBody(request, createTaskWebSchema);
    const now = new Date();
    const closed = isClosedStatus(body.status);

    const created = await prisma.task.create({
      data: {
        id: crypto.randomUUID(),
        userId: user.id,
        title: body.title,
        description: body.description ?? null,
        scheduledDate: body.scheduledDate ?? null,
        startMinutes: body.startMinutes ?? null,
        endMinutes: body.endMinutes ?? null,
        repeatRule: body.repeatRule,
        status: body.status,
        isCompleted: closed,
        completedAt: closed ? now : null,
        createdAt: now,
        updatedAt: now,
      },
    });

    return NextResponse.json({ task: taskRecordToWire(created) }, { status: 201 });
  } catch (err) {
    return jsonError(err);
  }
}
