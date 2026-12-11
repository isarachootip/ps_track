import {
  consumeAuthExchangeCode,
  createAuthExchangeCode,
  createRefreshSession,
  findAuthExchangeCodeByHash,
  findRefreshSessionByHash,
  revokeRefreshSessionByHash,
  upsertUserWithRole,
  type AuthExchangeCodeRecord,
  type RefreshSessionRecord,
  type UserRecord,
} from '@/lib/data/auth-repo';
import {
  ensureAdminsSeeded,
  findWhitelistByEmail,
  type WhitelistEntry,
} from '@/lib/data/whitelist-repo';
import type { Role, SessionTokensResponse } from '@/lib/domain/auth-schemas';
import {
  generateExchangeCode,
  generateRefreshToken,
  sha256Hex,
  signAccessToken,
} from '@/lib/domain/crypto';
import { getEnv } from '@/lib/domain/env';
import { AppError } from '@/lib/domain/errors';

const EXCHANGE_CODE_TTL_MS = 2 * 60 * 1000;
const REFRESH_TTL_MS = 30 * 24 * 60 * 60 * 1000;

export interface AuthServiceDeps {
  getConfig: () => { jwtSecret: string; adminEmails: string[] };
  ensureAdminsSeeded: (adminEmails: string[]) => Promise<void>;
  findWhitelistByEmail: (email: string) => Promise<WhitelistEntry | null>;
  upsertUserWithRole: (email: string, role: Role) => Promise<UserRecord>;
  createAuthExchangeCode: (input: {
    userId: string;
    codeHash: string;
    expiresAt: Date;
  }) => Promise<void>;
  findAuthExchangeCodeByHash: (codeHash: string) => Promise<AuthExchangeCodeRecord | null>;
  consumeAuthExchangeCode: (id: string) => Promise<boolean>;
  createRefreshSession: (input: {
    userId: string;
    tokenHash: string;
    expiresAt: Date;
  }) => Promise<void>;
  findRefreshSessionByHash: (tokenHash: string) => Promise<RefreshSessionRecord | null>;
  revokeRefreshSessionByHash: (tokenHash: string) => Promise<void>;
  now?: () => Date;
}

export function createAuthService(deps: AuthServiceDeps) {
  const getNow = (): Date => (deps.now ? deps.now() : new Date());

  async function requireActiveWhitelist(email: string): Promise<WhitelistEntry> {
    const { adminEmails } = deps.getConfig();
    await deps.ensureAdminsSeeded(adminEmails);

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
    async loginWithGoogleEmail(rawEmail: string): Promise<SessionTokensResponse> {
      const email = rawEmail.trim().toLowerCase();
      const whitelist = await requireActiveWhitelist(email);
      const user = await deps.upsertUserWithRole(email, whitelist.role);
      return issueSession(user);
    },

    async createMobileExchangeCode(rawEmail: string): Promise<string> {
      const email = rawEmail.trim().toLowerCase();
      const whitelist = await requireActiveWhitelist(email);
      const user = await deps.upsertUserWithRole(email, whitelist.role);

      const code = generateExchangeCode();
      await deps.createAuthExchangeCode({
        userId: user.id,
        codeHash: sha256Hex(code),
        expiresAt: new Date(getNow().getTime() + EXCHANGE_CODE_TTL_MS),
      });
      return code;
    },

    async exchangeMobileCode(rawCode: string): Promise<SessionTokensResponse> {
      const code = rawCode.trim();
      const record = await deps.findAuthExchangeCodeByHash(sha256Hex(code));
      if (!record || record.consumedAt || record.expiresAt.getTime() < getNow().getTime()) {
        throw new AppError(400, 'รหัสยืนยันเข้าสู่ระบบไม่ถูกต้องหรือหมดอายุ กรุณาลองใหม่');
      }

      const consumed = await deps.consumeAuthExchangeCode(record.id);
      if (!consumed) {
        throw new AppError(400, 'รหัสยืนยันเข้าสู่ระบบไม่ถูกต้องหรือหมดอายุ กรุณาลองใหม่');
      }

      const whitelist = await requireActiveWhitelist(record.user.email);
      const updatedUser = await deps.upsertUserWithRole(record.user.email, whitelist.role);
      return issueSession(updatedUser);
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
    return { jwtSecret: env.JWT_SECRET, adminEmails: env.ADMIN_EMAILS };
  },
  ensureAdminsSeeded,
  findWhitelistByEmail,
  upsertUserWithRole,
  createAuthExchangeCode,
  findAuthExchangeCodeByHash,
  consumeAuthExchangeCode,
  createRefreshSession,
  findRefreshSessionByHash,
  revokeRefreshSessionByHash,
});
