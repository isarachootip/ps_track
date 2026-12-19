import { NextRequest, NextResponse } from 'next/server';
import { deleteWebTask, updateWebTask } from '@/lib/data/task-repo';
import {
  recurrenceEditScopeSchema,
  updateTaskWebSchema,
} from '@/lib/domain/sync-schemas';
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
    const tasks = await updateWebTask(user.id, id, body);
    return NextResponse.json({ task: tasks[0], tasks });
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
    const rawScope = request.nextUrl.searchParams.get('scope') ?? 'single_only';
    const parsedScope = recurrenceEditScopeSchema.safeParse(rawScope);
    const scope = parsedScope.success ? parsedScope.data : 'single_only';
    const deletedCount = await deleteWebTask(user.id, id, scope);
    return NextResponse.json({ ok: true, deletedCount });
  } catch (err) {
    return jsonError(err);
  }
}
