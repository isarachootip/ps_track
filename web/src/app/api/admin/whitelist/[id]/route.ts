import { NextRequest, NextResponse } from 'next/server';
import { updateWhitelistSchema } from '@/lib/domain/auth-schemas';
import { requireAdmin } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';
import { editWhitelist, removeWhitelist } from '@/lib/services/whitelist-service';

interface RouteContext {
  params: Promise<{ id: string }>;
}

export async function PATCH(
  request: NextRequest,
  context: RouteContext,
): Promise<NextResponse> {
  try {
    const admin = await requireAdmin(request);
    const { id } = await context.params;
    const body = await parseJsonBody(request, updateWhitelistSchema);
    const entry = await editWhitelist(id, admin.email, body);
    return NextResponse.json({ entry });
  } catch (err) {
    return jsonError(err);
  }
}

export async function DELETE(
  request: NextRequest,
  context: RouteContext,
): Promise<NextResponse> {
  try {
    const admin = await requireAdmin(request);
    const { id } = await context.params;
    await removeWhitelist(id, admin.email);
    return NextResponse.json({ ok: true });
  } catch (err) {
    return jsonError(err);
  }
}
