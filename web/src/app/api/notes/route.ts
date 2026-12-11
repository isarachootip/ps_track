import crypto from 'node:crypto';
import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/data/prisma';
import { listActiveNotes, noteRecordToWire } from '@/lib/data/sync-repo';
import { createNoteWebSchema } from '@/lib/domain/sync-schemas';
import { requireAuth } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

export async function GET(request: NextRequest): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const notes = await listActiveNotes(user.id);
    return NextResponse.json({ notes });
  } catch (err) {
    return jsonError(err);
  }
}

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const body = await parseJsonBody(request, createNoteWebSchema);
    const now = new Date();

    const created = await prisma.note.create({
      data: {
        id: crypto.randomUUID(),
        userId: user.id,
        title: body.title,
        content: body.content,
        isPinned: body.isPinned,
        colorIndex: body.colorIndex,
        createdAt: now,
        updatedAt: now,
      },
    });

    return NextResponse.json({ note: noteRecordToWire(created) }, { status: 201 });
  } catch (err) {
    return jsonError(err);
  }
}
