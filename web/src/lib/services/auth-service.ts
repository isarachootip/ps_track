import {
  consumeOtpRecord,
  countRecentOtps,
  createOtpRecord,
  createRefreshSession,
  deleteOtpRecord,
  findLatestActiveOtp,
  findRefreshSessionByHash,
  incrementOtpAttempts,
  revokeRefreshSessionByHash,
  upsertUserWithRole,
  type OtpRecord,
  type RefreshSessionRecord,
  type UserRecord,
} from '@/lib/data/auth-repo';
import {
  ensureAdminSeeded,
  findWhitelistByEmail,
  type WhitelistEntry,
} from '@/lib/data/whitelist-repo';
import type { Role, SessionTokensResponse } from '@/lib/domain/auth-schemas';
import {
  generateOtpCode,
  generateRefreshToken,
  sha256Hex,
  signAccessToken,
  timingSafeEqualHex,
} from '@/lib/domain/crypto';
import { getEnv } from '@/lib/domain/env';
import { AppError } from '@/lib/domain/errors';
import { sendOtpEmail } from '@/lib/services/mail-service';

const OTP_TTL_MS = 10 * 60 * 1000;
const OTP_RATE_WINDOW_MS = 15 * 60 * 1000;
const OTP_MAX_REQUESTS_PER_WINDOW = 5;
const OTP_MAX_ATTEMPTS = 5;
const REFRESH_TTL_MS = 30 * 24 * 60 * 60 * 1000;

export interface AuthServiceDeps {
  getConfig: () => { jwtSecret: string; adminEmail: string };
  ensureAdminSeeded: (adminEmail: string) => Promise<void>;
  findWhitelistByEmail: (email: string) => Promise<WhitelistEntry | null>;
  countRecentOtps: (email: string, since: Date) => Promise<number>;
  createOtpRecord: (input: { email: string; codeHash: string; expiresAt: Date }) => Promise<OtpRecord>;
  findLatestActiveOtp: (email: string) => Promise<OtpRecord | null>;
  incrementOtpAttempts: (id: string) => Promise<void>;
  consumeOtpRecord: (id: string) => Promise<void>;
  deleteOtpRecord: (id: string) => Promise<void>;
  upsertUserWithRole: (email: string, role: Role) => Promise<UserRecord>;
  createRefreshSession: (input: { userId: string; tokenHash: string; expiresAt: Date }) => Promise<void>;
  findRefreshSessionByHash: (tokenHash: string) => Promise<RefreshSessionRecord | null>;
  revokeRefreshSessionByHash: (tokenHash: string) => Promise<void>;
  sendOtpEmail: (email: string, code: string) => Promise<void>;
  now?: () => Date;
}

export function createAuthService(deps: AuthServiceDeps) {
  const getNow = (): Date => (deps.now ? deps.now() : new Date());

  async function requireActiveWhitelist(email: string): Promise<WhitelistEntry> {
    const { adminEmail } = deps.getConfig();
    await deps.ensureAdminSeeded(adminEmail);

    const entry = await deps.findWhitelistByEmail(email);
    if (!entry || !entry.isActive) {
      throw new AppError(403, 'อีเมลนี้ไม่ได้รับอนุญาตให้เข้าใช้งานระบบ (ไม่อยู่ใน Whitelist)');
    }
    return entry;
  }

  async function issueSession(user: UserRecord): Promise<SessionTokensResponse> {
    const { jwtSecret } = deps.getConfig();
    const accessToken = await signAccessToken(user, jwtSecret);
    const refreshToken = generateRefreshToken();
    const expiresAt = new Date(getNow().getTime() + REFRESH_TTL_MS);

    await deps.createRefreshSession({
      userId: user.id,
      tokenHash: sha256Hex(refreshToken),
      expiresAt,
    });

    return {
      accessToken,
      refreshToken,
      user: { email: user.email, role: user.role },
    };
  }

  return {
    async requestOtp(rawEmail: string): Promise<void> {
      const email = rawEmail.trim().toLowerCase();
      await requireActiveWhitelist(email);

      const since = new Date(getNow().getTime() - OTP_RATE_WINDOW_MS);
      const recentCount = await deps.countRecentOtps(email, since);
      if (recentCount >= OTP_MAX_REQUESTS_PER_WINDOW) {
        throw new AppError(429, 'ขอรหัส OTP บ่อยเกินไป กรุณารอสักครู่แล้วลองใหม่');
      }

      const code = generateOtpCode();
      const otpRecord = await deps.createOtpRecord({
        email,
        codeHash: sha256Hex(code),
        expiresAt: new Date(getNow().getTime() + OTP_TTL_MS),
      });
      try {
        await deps.sendOtpEmail(email, code);
      } catch (err) {
        await deps.deleteOtpRecord(otpRecord.id).catch(() => undefined);
        throw err;
      }
    },

    async verifyOtp(rawEmail: string, rawCode: string): Promise<SessionTokensResponse> {
      const email = rawEmail.trim().toLowerCase();
      const code = rawCode.trim();
      const whitelist = await requireActiveWhitelist(email);

      const otp = await deps.findLatestActiveOtp(email);
      if (!otp) {
        throw new AppError(400, 'ไม่พบรหัส OTP ที่ใช้งานได้ กรุณาขอรหัสใหม่');
      }
      if (otp.expiresAt.getTime() < getNow().getTime()) {
        throw new AppError(400, 'รหัส OTP หมดอายุแล้ว กรุณาขอรหัสใหม่');
      }
      if (otp.attempts >= OTP_MAX_ATTEMPTS) {
        throw new AppError(429, 'กรอกรหัส OTP ผิดเกินจำนวนครั้งที่กำหนด กรุณาขอรหัสใหม่');
      }

      const matched = timingSafeEqualHex(otp.codeHash, sha256Hex(code));
      if (!matched) {
        await deps.incrementOtpAttempts(otp.id);
        throw new AppError(400, 'รหัส OTP ไม่ถูกต้อง');
      }

      await deps.consumeOtpRecord(otp.id);
      const user = await deps.upsertUserWithRole(email, whitelist.role);
      return issueSession(user);
    },

    async refreshSession(refreshToken: string): Promise<SessionTokensResponse> {
      const tokenHash = sha256Hex(refreshToken);
      const session = await deps.findRefreshSessionByHash(tokenHash);
      if (!session || session.revokedAt || session.expiresAt.getTime() < getNow().getTime()) {
        throw new AppError(401, 'เซสชันหมดอายุ กรุณาเข้าสู่ระบบใหม่');
      }

      const whitelist = await requireActiveWhitelist(session.user.email);
      await deps.revokeRefreshSessionByHash(tokenHash);
      const updatedUser = await deps.upsertUserWithRole(session.user.email, whitelist.role);
      return issueSession(updatedUser);
    },

    async logout(refreshToken?: string): Promise<void> {
      if (!refreshToken) return;
      await deps.revokeRefreshSessionByHash(sha256Hex(refreshToken));
    },
  };
}

export const authService = createAuthService({
  getConfig: () => {
    const env = getEnv();
    return { jwtSecret: env.JWT_SECRET, adminEmail: env.ADMIN_EMAIL };
  },
  ensureAdminSeeded,
  findWhitelistByEmail,
  countRecentOtps,
  createOtpRecord,
  findLatestActiveOtp,
  incrementOtpAttempts,
  consumeOtpRecord,
  deleteOtpRecord,
  upsertUserWithRole,
  createRefreshSession,
  findRefreshSessionByHash,
  revokeRefreshSessionByHash,
  sendOtpEmail,
});
