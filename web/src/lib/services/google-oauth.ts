import { createRemoteJWKSet, jwtVerify } from 'jose';
import { z } from 'zod';
import { AppError } from '@/lib/domain/errors';

const GOOGLE_AUTH_ENDPOINT = 'https://accounts.google.com/o/oauth2/v2/auth';
const GOOGLE_TOKEN_ENDPOINT = 'https://oauth2.googleapis.com/token';
const GOOGLE_JWKS = createRemoteJWKSet(
  new URL('https://www.googleapis.com/oauth2/v3/certs'),
);

const googleTokenResponseSchema = z.object({
  id_token: z.string().min(1),
  access_token: z.string().optional(),
});

export function buildGoogleAuthUrl(params: {
  clientId: string;
  redirectUri: string;
  state: string;
}): string {
  const url = new URL(GOOGLE_AUTH_ENDPOINT);
  url.searchParams.set('client_id', params.clientId);
  url.searchParams.set('redirect_uri', params.redirectUri);
  url.searchParams.set('response_type', 'code');
  url.searchParams.set('scope', 'openid email profile');
  url.searchParams.set('prompt', 'select_account');
  url.searchParams.set('state', params.state);
  return url.toString();
}

export async function exchangeGoogleAuthCode(params: {
  code: string;
  clientId: string;
  clientSecret: string;
  redirectUri: string;
}): Promise<{ idToken: string }> {
  const body = new URLSearchParams({
    code: params.code,
    client_id: params.clientId,
    client_secret: params.clientSecret,
    redirect_uri: params.redirectUri,
    grant_type: 'authorization_code',
  });

  const response = await fetch(GOOGLE_TOKEN_ENDPOINT, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: body.toString(),
    cache: 'no-store',
  });

  if (!response.ok) {
    const errText = await response.text().catch(() => '');
    console.error('[Google OAuth Token Error]', response.status, errText);
    throw new AppError(502, 'ไม่สามารถยืนยันตัวตนกับ Google ได้ กรุณาลองใหม่อีกครั้ง');
  }

  const raw: unknown = await response.json();
  const parsed = googleTokenResponseSchema.safeParse(raw);
  if (!parsed.success) {
    throw new AppError(502, 'ข้อมูลตอบกลับจาก Google ไม่สมบูรณ์');
  }
  return { idToken: parsed.data.id_token };
}

export async function verifyGoogleIdToken(
  idToken: string,
  clientId: string,
): Promise<{ email: string }> {
  const { payload } = await jwtVerify(idToken, GOOGLE_JWKS, {
    issuer: ['https://accounts.google.com', 'accounts.google.com'],
    audience: clientId,
  });

  const email = payload.email;
  const emailVerified = payload.email_verified;

  if (typeof email !== 'string' || emailVerified !== true) {
    throw new AppError(403, 'บัญชี Google นี้ยังไม่ได้ยืนยันอีเมล');
  }

  return { email: email.trim().toLowerCase() };
}
