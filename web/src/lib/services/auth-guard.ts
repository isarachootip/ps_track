import { NextRequest, NextResponse } from 'next/server';
import type { AuthUserPayload, SessionTokensResponse } from '@/lib/domain/auth-schemas';
import { verifyAccessToken } from '@/lib/domain/crypto';
import { getEnv } from '@/lib/domain/env';
import { AppError } from '@/lib/domain/errors';

export const ACCESS_COOKIE = 'pt_access_token';
export const REFRESH_COOKIE = 'pt_refresh_token';

export async function getAuthenticatedUser(
  request: NextRequest,
): Promise<AuthUserPayload | null> {
  const authHeader = request.headers.get('authorization');
  let token: string | null = null;

  if (authHeader && authHeader.toLowerCase().startsWith('bearer ')) {
    token = authHeader.slice(7).trim();
  } else {
    token = request.cookies.get(ACCESS_COOKIE)?.value ?? null;
  }

  if (!token) return null;
  return verifyAccessToken(token, getEnv().JWT_SECRET);
}

export async function requireAuth(request: NextRequest): Promise<AuthUserPayload> {
  const user = await getAuthenticatedUser(request);
  if (!user) {
    throw new AppError(401, 'กรุณาเข้าสู่ระบบก่อนใช้งาน');
  }
  return user;
}

export async function requireAdmin(request: NextRequest): Promise<AuthUserPayload> {
  const user = await requireAuth(request);
  if (user.role !== 'ADMIN') {
    throw new AppError(403, 'ต้องใช้สิทธิ์ผู้ดูแลระบบ (ADMIN)');
  }
  return user;
}

export function attachSessionCookies(
  response: NextResponse,
  session: SessionTokensResponse,
): void {
  const secure = process.env.NODE_ENV === 'production';
  response.cookies.set(ACCESS_COOKIE, session.accessToken, {
    httpOnly: true,
    sameSite: 'lax',
    secure,
    path: '/',
    maxAge: 15 * 60,
  });
  response.cookies.set(REFRESH_COOKIE, session.refreshToken, {
    httpOnly: true,
    sameSite: 'lax',
    secure,
    path: '/',
    maxAge: 30 * 24 * 60 * 60,
  });
}

export function clearSessionCookies(response: NextResponse): void {
  response.cookies.set(ACCESS_COOKIE, '', { httpOnly: true, path: '/', maxAge: 0 });
  response.cookies.set(REFRESH_COOKIE, '', { httpOnly: true, path: '/', maxAge: 0 });
}
