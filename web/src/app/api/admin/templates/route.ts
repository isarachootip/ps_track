import { NextRequest, NextResponse } from 'next/server';
import {
  createAdminTemplate,
  listAllAdminTemplates,
} from '@/lib/data/personal-template-repo';
import { createTemplateSchema } from '@/lib/domain/personal-template-schemas';
import { requireAdmin } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

export async function GET(request: NextRequest): Promise<NextResponse> {
  try {
    await requireAdmin(request);
    const templates = await listAllAdminTemplates();
    return NextResponse.json({ templates });
  } catch (err) {
    return jsonError(err);
  }
}

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    await requireAdmin(request);
    const body = await parseJsonBody(request, createTemplateSchema);
    const template = await createAdminTemplate(body);
    return NextResponse.json({ template }, { status: 201 });
  } catch (err) {
    return jsonError(err);
  }
}
