import { describe, expect, it, vi } from 'vitest';
import { createAuthService, type AuthServiceDeps } from '@/lib/services/auth-service';
import type { OtpRecord, RefreshSessionRecord } from '@/lib/data/auth-repo';
import type { WhitelistEntry } from '@/lib/data/whitelist-repo';

function makeHarness(initialWhitelist: WhitelistEntry[] = []) {
  const whitelist = new Map<string, WhitelistEntry>(
    initialWhitelist.map((w) => [w.email, w]),
  );
  const otps: OtpRecord[] = [];
  const sessions = new Map<string, RefreshSessionRecord>();
  const sentEmails: Array<{ email: string; code: string }> = [];
  let currentTime = new Date('2026-12-11T10:00:00.000Z');

  const deps: AuthServiceDeps = {
    getConfig: () => ({
      jwtSecret: 'test-jwt-secret-must-be-at-least-32-chars',
      adminEmail: 'admin@gmail.com',
    }),
    ensureAdminSeeded: vi.fn(async (adminEmail: string) => {
      if (!whitelist.has(adminEmail)) {
        whitelist.set(adminEmail, {
          id: 'w-admin',
          email: adminEmail,
          role: 'ADMIN',
          isActive: true,
          note: 'Seeded',
          createdAt: currentTime,
          updatedAt: currentTime,
        });
      }
    }),
    findWhitelistByEmail: vi.fn(async (email) => whitelist.get(email) ?? null),
    countRecentOtps: vi.fn(async (email, since) =>
      otps.filter((o) => o.email === email && o.createdAt >= since).length,
    ),
    createOtpRecord: vi.fn(async ({ email, codeHash, expiresAt }) => {
      const rec: OtpRecord = {
        id: `otp-${otps.length + 1}`,
        email,
        codeHash,
        expiresAt,
        attempts: 0,
        consumedAt: null,
        createdAt: currentTime,
      };
      otps.push(rec);
      return rec;
    }),
    findLatestActiveOtp: vi.fn(async (email) => {
      const active = otps.filter((o) => o.email === email && !o.consumedAt);
      return active.at(-1) ?? null;
    }),
    incrementOtpAttempts: vi.fn(async (id) => {
      const found = otps.find((o) => o.id === id);
      if (found) found.attempts += 1;
    }),
    consumeOtpRecord: vi.fn(async (id) => {
      const found = otps.find((o) => o.id === id);
      if (found) found.consumedAt = currentTime;
    }),
    deleteOtpRecord: vi.fn(async (id) => {
      const idx = otps.findIndex((o) => o.id === id);
      if (idx >= 0) otps.splice(idx, 1);
    }),
    upsertUserWithRole: vi.fn(async (email, role) => ({
      id: `user-${email}`,
      email,
      role,
    })),
    createRefreshSession: vi.fn(async ({ userId, tokenHash, expiresAt }) => {
      const email = userId.replace(/^user-/, '');
      const role = whitelist.get(email)?.role ?? 'USER';
      sessions.set(tokenHash, {
        id: `sess-${sessions.size + 1}`,
        userId,
        tokenHash,
        expiresAt,
        revokedAt: null,
        user: { id: userId, email, role },
      });
    }),
    findRefreshSessionByHash: vi.fn(async (hash) => sessions.get(hash) ?? null),
    revokeRefreshSessionByHash: vi.fn(async (hash) => {
      const found = sessions.get(hash);
      if (found) found.revokedAt = currentTime;
    }),
    sendOtpEmail: vi.fn(async (email, code) => {
      sentEmails.push({ email, code });
    }),
    now: () => currentTime,
  };

  return {
    service: createAuthService(deps),
    deps,
    otps,
    sentEmails,
    advanceMinutes: (mins: number) => {
      currentTime = new Date(currentTime.getTime() + mins * 60 * 1000);
    },
  };
}

describe('authService', () => {
  it('rejects emails not in whitelist', async () => {
    const { service } = makeHarness();
    await expect(service.requestOtp('stranger@gmail.com')).rejects.toThrow(
      'Whitelist',
    );
  });

  it('auto-seeds ADMIN_EMAIL and completes OTP login + refresh rotation', async () => {
    const { service, sentEmails } = makeHarness();
    await service.requestOtp('admin@gmail.com');
    expect(sentEmails).toHaveLength(1);

    const session = await service.verifyOtp('admin@gmail.com', sentEmails[0]!.code);
    expect(session.user).toEqual({ email: 'admin@gmail.com', role: 'ADMIN' });
    expect(session.accessToken.length).toBeGreaterThan(20);

    const rotated = await service.refreshSession(session.refreshToken);
    expect(rotated.refreshToken).not.toBe(session.refreshToken);

    await expect(service.refreshSession(session.refreshToken)).rejects.toThrow(
      'เซสชันหมดอายุ',
    );
  });

  it('enforces OTP expiry and max wrong attempts', async () => {
    const { service, sentEmails, advanceMinutes } = makeHarness();
    await service.requestOtp('admin@gmail.com');
    await expect(service.verifyOtp('admin@gmail.com', '000000')).rejects.toThrow(
      'ไม่ถูกต้อง',
    );

    advanceMinutes(11);
    await expect(
      service.verifyOtp('admin@gmail.com', sentEmails[0]!.code),
    ).rejects.toThrow('หมดอายุ');
  });

  it('enforces rate limit on OTP requests', async () => {
    const { service } = makeHarness();
    for (let i = 0; i < 5; i += 1) {
      await service.requestOtp('admin@gmail.com');
    }
    await expect(service.requestOtp('admin@gmail.com')).rejects.toThrow('บ่อยเกินไป');
  });

  it('rolls back OTP record if sending email fails so rate limit is not consumed', async () => {
    const { service, deps, otps } = makeHarness();
    vi.mocked(deps.sendOtpEmail).mockRejectedValueOnce(new Error('SMTP down'));

    await expect(service.requestOtp('admin@gmail.com')).rejects.toThrow('SMTP down');
    expect(deps.deleteOtpRecord).toHaveBeenCalledTimes(1);
    expect(otps).toHaveLength(0);
  });
});
