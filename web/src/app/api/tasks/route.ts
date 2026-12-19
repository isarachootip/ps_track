import { NextRequest, NextResponse } from 'next/server';
import { listActiveTasks } from '@/lib/data/sync-repo';
import { createWebTasks } from '@/lib/data/task-repo';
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
    const tasks = await createWebTasks(user.id, body);
    return NextResponse.json({ task: tasks[0], tasks }, { status: 201 });
  } catch (err) {
    return jsonError(err);
  }
}
