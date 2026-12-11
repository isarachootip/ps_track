import { NextRequest, NextResponse } from 'next/server';
import { refreshSessionSchema } from '@/lib/domain/auth-schemas';
import { AppError } from '@/lib/domain/errors';
import { attachSessionCookies, REFRESH_COOKIE } from '@/lib/services/auth-guard';
import { authService } from '@/lib/services/auth-service';
import { jsonError } from '@/lib/services/http-helpers';

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    let token: string | undefined;
    try {
      const raw = (await request.json()) as { refreshToken?: unknown };
      const parsed = refreshSessionSchema.safeParse(raw);
      if (parsed.success) token = parsed.data.refreshToken;
    } catch {
      // Allow cookie-only refresh for web clients.
    }

    token = token ?? request.cookies.get(REFRESH_COOKIE)?.value;
    if (!token) {
      throw new AppError(401, 'ไม่พบ Refresh Token');
    }

    const session = await authService.refreshSession(token);
    const response = NextResponse.json(session);
    attachSessionCookies(response, session);
    return response;
  } catch (err) {
    return jsonError(err);
  }
}
