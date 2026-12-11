import { describe, expect, it, vi } from 'vitest';
import { createAuthService, type AuthServiceDeps } from '@/lib/services/auth-service';
import type {
  AuthExchangeCodeRecord,
  RefreshSessionRecord,
  UserRecord,
} from '@/lib/data/auth-repo';
import type { WhitelistEntry } from '@/lib/data/whitelist-repo';

function makeHarness(initialWhitelist: WhitelistEntry[] = []) {
  const whitelist = new Map<string, WhitelistEntry>(
    initialWhitelist.map((w) => [w.email, w]),
  );
  const users = new Map<string, UserRecord>();
  const exchangeCodes = new Map<string, AuthExchangeCodeRecord>();
  const sessions = new Map<string, RefreshSessionRecord>();
  let currentTime = new Date('2026-12-11T10:00:00.000Z');

  const deps: AuthServiceDeps = {
    getConfig: () => ({
      jwtSecret: 'test-jwt-secret-must-be-at-least-32-chars',
      adminEmails: ['isarachootip@gmail.com', 'chapirak@gmail.com'],
    }),
    ensureAdminsSeeded: vi.fn(async (adminEmails: string[]) => {
      for (const adminEmail of adminEmails) {
        if (!whitelist.has(adminEmail)) {
          whitelist.set(adminEmail, {
            id: `w-${adminEmail}`,
            email: adminEmail,
            role: 'ADMIN',
            isActive: true,
            note: 'Seeded',
            createdAt: currentTime,
            updatedAt: currentTime,
          });
        }
      }
    }),
    findWhitelistByEmail: vi.fn(async (email) => whitelist.get(email) ?? null),
    upsertUserWithRole: vi.fn(async (email, role) => {
      const user: UserRecord = { id: `user-${email}`, email, role };
      users.set(user.id, user);
      return user;
    }),
    createAuthExchangeCode: vi.fn(async ({ userId, codeHash, expiresAt }) => {
      const user = users.get(userId)!;
      exchangeCodes.set(codeHash, {
        id: `ex-${exchangeCodes.size + 1}`,
        userId,
        codeHash,
        expiresAt,
        consumedAt: null,
        user,
      });
    }),
    findAuthExchangeCodeByHash: vi.fn(async (hash) => exchangeCodes.get(hash) ?? null),
    consumeAuthExchangeCode: vi.fn(async (id) => {
      for (const record of exchangeCodes.values()) {
        if (record.id === id && record.consumedAt === null) {
          record.consumedAt = currentTime;
          return true;
        }
      }
      return false;
    }),
    createRefreshSession: vi.fn(async ({ userId, tokenHash, expiresAt }) => {
      const user = users.get(userId)!;
      sessions.set(tokenHash, {
        id: `sess-${sessions.size + 1}`,
        userId,
        tokenHash,
        expiresAt,
        revokedAt: null,
        user,
      });
    }),
    findRefreshSessionByHash: vi.fn(async (hash) => sessions.get(hash) ?? null),
    revokeRefreshSessionByHash: vi.fn(async (hash) => {
      const found = sessions.get(hash);
      if (found) found.revokedAt = currentTime;
    }),
    now: () => currentTime,
  };

  return {
    service: createAuthService(deps),
    whitelist,
    advanceMinutes: (mins: number) => {
      currentTime = new Date(currentTime.getTime() + mins * 60 * 1000);
    },
  };
}

describe('authService (Google OAuth + Whitelist)', () => {
  it('rejects Google emails not in whitelist', async () => {
    const { service } = makeHarness();
    await expect(service.loginWithGoogleEmail('stranger@gmail.com')).rejects.toThrow(
      'Whitelist',
    );
  });

  it('auto-seeds multiple ADMIN_EMAILs and completes Google web login + refresh rotation', async () => {
    const { service } = makeHarness();
    const session1 = await service.loginWithGoogleEmail('IsaraChootip@gmail.com');
    expect(session1.user).toEqual({ email: 'isarachootip@gmail.com', role: 'ADMIN' });
    expect(session1.accessToken.length).toBeGreaterThan(20);

    const session2 = await service.loginWithGoogleEmail('chapirak@gmail.com');
    expect(session2.user).toEqual({ email: 'chapirak@gmail.com', role: 'ADMIN' });

    const rotated = await service.refreshSession(session1.refreshToken);
    expect(rotated.refreshToken).not.toBe(session1.refreshToken);

    await expect(service.refreshSession(session1.refreshToken)).rejects.toThrow(
      'เซสชันหมดอายุ',
    );
  });

  it('issues one-time mobile exchange code and rejects reuse', async () => {
    const { service } = makeHarness();
    const code = await service.createMobileExchangeCode('chapirak@gmail.com');
    expect(code.length).toBeGreaterThan(20);

    const session = await service.exchangeMobileCode(code);
    expect(session.user).toEqual({ email: 'chapirak@gmail.com', role: 'ADMIN' });

    await expect(service.exchangeMobileCode(code)).rejects.toThrow('ไม่ถูกต้องหรือหมดอายุ');
  });

  it('rejects expired mobile exchange codes', async () => {
    const { service, advanceMinutes } = makeHarness();
    const code = await service.createMobileExchangeCode('isarachootip@gmail.com');
    advanceMinutes(3);

    await expect(service.exchangeMobileCode(code)).rejects.toThrow('ไม่ถูกต้องหรือหมดอายุ');
  });

  it('rejects deactivated whitelist users on login and refresh', async () => {
    const { service, whitelist } = makeHarness([
      {
        id: 'w-user',
        email: 'member@gmail.com',
        role: 'USER',
        isActive: true,
        note: null,
        createdAt: new Date('2026-12-11T09:00:00.000Z'),
        updatedAt: new Date('2026-12-11T09:00:00.000Z'),
      },
    ]);

    const session = await service.loginWithGoogleEmail('member@gmail.com');
    whitelist.get('member@gmail.com')!.isActive = false;

    await expect(service.refreshSession(session.refreshToken)).rejects.toThrow('Whitelist');
  });
});
