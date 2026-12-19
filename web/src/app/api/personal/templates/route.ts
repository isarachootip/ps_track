import { NextRequest, NextResponse } from 'next/server';
import { listAssignedTemplatesForEmail } from '@/lib/data/personal-template-repo';
import { requireAuth } from '@/lib/services/auth-guard';
import { jsonError } from '@/lib/services/http-helpers';

export async function GET(request: NextRequest): Promise<NextResponse> {
  try {
    const user = await requireAuth(request);
    const templates = await listAssignedTemplatesForEmail(user.email);
    return NextResponse.json({ templates });
  } catch (err) {
    return jsonError(err);
  }
}
