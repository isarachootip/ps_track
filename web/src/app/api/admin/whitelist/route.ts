import { NextRequest, NextResponse } from 'next/server';
import { createWhitelistSchema } from '@/lib/domain/auth-schemas';
import { requireAdmin } from '@/lib/services/auth-guard';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';
import { addWhitelist, getWhitelist } from '@/lib/services/whitelist-service';

export async function GET(request: NextRequest): Promise<NextResponse> {
  try {
    await requireAdmin(request);
    const entries = await getWhitelist();
    return NextResponse.json({ entries });
  } catch (err) {
    return jsonError(err);
  }
}

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    await requireAdmin(request);
    const body = await parseJsonBody(request, createWhitelistSchema);
    const entry = await addWhitelist(body);
    return NextResponse.json({ entry }, { status: 201 });
  } catch (err) {
    return jsonError(err);
  }
}
