import { NextRequest, NextResponse } from 'next/server';
import {
  deleteAdminTemplate,
  updateAdminTemplate,
} from '@/lib/data/personal-template-repo';
import { updateTemplateSchema } from '@/lib/domain/personal-template-schemas';
import { requireAdmin } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

interface RouteContext {
  params: Promise<{ id: string }>;
}

export async function PATCH(
  request: NextRequest,
  context: RouteContext,
): Promise<NextResponse> {
  try {
    await requireAdmin(request);
    const { id } = await context.params;
    const body = await parseJsonBody(request, updateTemplateSchema);
    const template = await updateAdminTemplate(id, body);
    return NextResponse.json({ template });
  } catch (err) {
    return jsonError(err);
  }
}

export async function DELETE(
  request: NextRequest,
  context: RouteContext,
): Promise<NextResponse> {
  try {
    await requireAdmin(request);
    const { id } = await context.params;
    await deleteAdminTemplate(id);
    return NextResponse.json({ ok: true });
  } catch (err) {
    return jsonError(err);
  }
}
