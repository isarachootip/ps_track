import { NextRequest, NextResponse } from 'next/server';
import { verifyOtpSchema } from '@/lib/domain/auth-schemas';
import { attachSessionCookies } from '@/lib/services/auth-guard';
import { authService } from '@/lib/services/auth-service';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    const body = await parseJsonBody(request, verifyOtpSchema);
    const session = await authService.verifyOtp(body.email, body.code);
    const response = NextResponse.json(session);
    attachSessionCookies(response, session);
    return response;
  } catch (err) {
    return jsonError(err);
  }
}
