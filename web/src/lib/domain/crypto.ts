import crypto from 'node:crypto';
import { SignJWT, jwtVerify } from 'jose';
import type { AuthUserPayload, OAuthPlatform, Role } from '@/lib/domain/auth-schemas';

const ACCESS_TOKEN_TTL = '15m';
const OAUTH_STATE_TTL = '10m';

export function generateOtpCode(): string {
  const num = crypto.randomInt(0, 1_000_000);
  return num.toString().padStart(6, '0');
}

export function generateRefreshToken(): string {
  return crypto.randomBytes(32).toString('base64url');
}

export function generateExchangeCode(): string {
  return crypto.randomBytes(32).toString('base64url');
}

export function generateOAuthNonce(): string {
  return crypto.randomBytes(16).toString('base64url');
}

export function sha256Hex(value: string): string {
  return crypto.createHash('sha256').update(value, 'utf8').digest('hex');
}

export function timingSafeEqualHex(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  const bufA = Buffer.from(a, 'hex');
  const bufB = Buffer.from(b, 'hex');
  if (bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

export async function signAccessToken(
  user: AuthUserPayload,
  secret: string,
): Promise<string> {
  const key = new TextEncoder().encode(secret);
  return new SignJWT({ email: user.email, role: user.role })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject(user.id)
    .setIssuedAt()
    .setExpirationTime(ACCESS_TOKEN_TTL)
    .sign(key);
}

export async function verifyAccessToken(
  token: string,
  secret: string,
): Promise<AuthUserPayload | null> {
  try {
    const key = new TextEncoder().encode(secret);
    const { payload } = await jwtVerify(token, key, { algorithms: ['HS256'] });
    const id = payload.sub;
    const email = payload.email;
    const role = payload.role;
    if (
      typeof id !== 'string' ||
      typeof email !== 'string' ||
      (role !== 'USER' && role !== 'ADMIN')
    ) {
      return null;
    }
    return { id, email, role: role as Role };
  } catch {
    return null;
  }
}

export interface OAuthStatePayload {
  platform: OAuthPlatform;
  nonce: string;
}

export async function signOAuthState(
  state: OAuthStatePayload,
  secret: string,
): Promise<string> {
  const key = new TextEncoder().encode(secret);
  return new SignJWT({ typ: 'oauth_state', platform: state.platform, nonce: state.nonce })
    .setProtectedHeader({ alg: 'HS256' })
    .setIssuedAt()
    .setExpirationTime(OAUTH_STATE_TTL)
    .sign(key);
}

export async function verifyOAuthState(
  token: string,
  secret: string,
): Promise<OAuthStatePayload | null> {
  try {
    const key = new TextEncoder().encode(secret);
    const { payload } = await jwtVerify(token, key, { algorithms: ['HS256'] });
    const typ = payload.typ;
    const platform = payload.platform;
    const nonce = payload.nonce;
    if (
      typ !== 'oauth_state' ||
      (platform !== 'web' && platform !== 'mobile') ||
      typeof nonce !== 'string' ||
      nonce.length < 8
    ) {
      return null;
    }
    return { platform, nonce };
  } catch {
    return null;
  }
}
