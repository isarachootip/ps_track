import { NextRequest, NextResponse } from 'next/server';
import {
  attachSessionCookies,
  getAuthenticatedUser,
  REFRESH_COOKIE,
} from '@/lib/services/auth-guard';
import { authService } from '@/lib/services/auth-service';

export async function GET(request: NextRequest): Promise<NextResponse> {
  const user = await getAuthenticatedUser(request);
  if (user) {
    return NextResponse.json({ user: { email: user.email, role: user.role } });
  }

  const refreshToken = request.cookies.get(REFRESH_COOKIE)?.value;
  if (!refreshToken) {
    return NextResponse.json({ user: null }, { status: 401 });
  }

  try {
    const session = await authService.refreshSession(refreshToken);
    const response = NextResponse.json({ user: session.user });
    attachSessionCookies(response, session);
    return response;
  } catch {
    return NextResponse.json({ user: null }, { status: 401 });
  }
}
