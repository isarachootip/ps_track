import { NextRequest, NextResponse } from 'next/server';
import { logoutSchema } from '@/lib/domain/auth-schemas';
import { clearSessionCookies, REFRESH_COOKIE } from '@/lib/services/auth-guard';
import { authService } from '@/lib/services/auth-service';
import { jsonError } from '@/lib/services/http-helpers';

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    let token: string | undefined;
    try {
      const raw = (await request.json()) as { refreshToken?: unknown };
      const parsed = logoutSchema.safeParse(raw);
      if (parsed.success) token = parsed.data.refreshToken;
    } catch {
      // Allow empty body.
    }

    await authService.logout(token ?? request.cookies.get(REFRESH_COOKIE)?.value);
    const response = NextResponse.json({ ok: true });
    clearSessionCookies(response);
    return response;
  } catch (err) {
    return jsonError(err);
  }
}
