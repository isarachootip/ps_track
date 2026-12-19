import { NextRequest, NextResponse } from 'next/server';
import { applyDeltaSync } from '@/lib/data/sync-repo';
import { syncRequestSchema } from '@/lib/domain/sync-schemas';
import { requireAuth } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const body = await parseJsonBody(request, syncRequestSchema);

    const result = await applyDeltaSync({
      userId: user.id,
      userEmail: user.email,
      lastSyncedAt: body.lastSyncedAt ? new Date(body.lastSyncedAt) : null,
      tasks: body.tasks,
      notes: body.notes,
    });

    return NextResponse.json({
      serverTime: result.serverTime.toISOString(),
      tasks: result.tasks,
      notes: result.notes,
      personalTemplates: result.personalTemplates,
    });
  } catch (err) {
    return jsonError(err);
  }
}
