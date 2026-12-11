import { NextRequest, NextResponse } from 'next/server';
import { googleExchangeSchema } from '@/lib/domain/auth-schemas';
import { authService } from '@/lib/services/auth-service';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    const body = await parseJsonBody(request, googleExchangeSchema);
    const session = await authService.exchangeMobileCode(body.code);
    return NextResponse.json(session);
  } catch (err) {
    return jsonError(err);
  }
}
