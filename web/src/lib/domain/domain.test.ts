import { describe, expect, it } from 'vitest';
import {
  generateOtpCode,
  sha256Hex,
  signAccessToken,
  signOAuthState,
  timingSafeEqualHex,
  verifyAccessToken,
  verifyOAuthState,
} from '@/lib/domain/crypto';
import { getEnv, parseAdminEmailList, resetEnvCacheForTest } from '@/lib/domain/env';
import { isClosedStatus, shouldAcceptIncoming } from '@/lib/domain/sync-merge';
import { requestOtpSchema, verifyOtpSchema } from '@/lib/domain/auth-schemas';
import { syncRequestSchema } from '@/lib/domain/sync-schemas';

describe('crypto helpers', () => {
  it('generates a 6-digit numeric OTP', () => {
    for (let i = 0; i < 20; i += 1) {
      const code = generateOtpCode();
      expect(code).toMatch(/^\d{6}$/);
    }
  });

  it('compares sha256 hex hashes safely', () => {
    const a = sha256Hex('123456');
    const b = sha256Hex('123456');
    const c = sha256Hex('654321');
    expect(timingSafeEqualHex(a, b)).toBe(true);
    expect(timingSafeEqualHex(a, c)).toBe(false);
  });

  it('signs and verifies JWT access tokens', async () => {
    const secret = 'test-secret-that-is-at-least-32-characters-long';
    const token = await signAccessToken(
      { id: 'u1', email: 'admin@gmail.com', role: 'ADMIN' },
      secret,
    );
    const verified = await verifyAccessToken(token, secret);
    expect(verified).toEqual({ id: 'u1', email: 'admin@gmail.com', role: 'ADMIN' });
    expect(await verifyAccessToken(token, 'wrong-secret-32-characters-minimum!')).toBeNull();
  });

  it('signs and verifies OAuth state tokens', async () => {
    const secret = 'test-secret-that-is-at-least-32-characters-long';
    const token = await signOAuthState({ platform: 'mobile', nonce: 'nonce12345' }, secret);
    expect(await verifyOAuthState(token, secret)).toEqual({
      platform: 'mobile',
      nonce: 'nonce12345',
    });
    expect(await verifyOAuthState(token, 'wrong-secret-32-characters-minimum!')).toBeNull();
  });
});

describe('env multi-admin and quote cleaning', () => {
  it('parses comma-separated ADMIN_EMAIL and strips quotes', () => {
    expect(
      parseAdminEmailList('IsaraChootip@gmail.com, chapirak@gmail.com, isarachootip@gmail.com'),
    ).toEqual(['isarachootip@gmail.com', 'chapirak@gmail.com']);

    const prev = { ...process.env };
    try {
      process.env.DATABASE_URL = '"postgresql://u:p@localhost:5432/db"';
      process.env.JWT_SECRET = '"12345678901234567890123456789012"';
      process.env.ADMIN_EMAIL = '"isarachootip@gmail.com, chapirak@gmail.com"';
      process.env.GOOGLE_CLIENT_ID = '"client-id.apps.googleusercontent.com"';
      process.env.GOOGLE_CLIENT_SECRET = '"GOCSPX-secret"';
      process.env.NEXT_PUBLIC_APP_URL = '"https://pt.tamadee.online/"';
      resetEnvCacheForTest();

      const env = getEnv();
      expect(env.ADMIN_EMAILS).toEqual(['isarachootip@gmail.com', 'chapirak@gmail.com']);
      expect(env.GOOGLE_CLIENT_ID).toBe('client-id.apps.googleusercontent.com');
      expect(env.GOOGLE_CLIENT_SECRET).toBe('GOCSPX-secret');
      expect(env.APP_URL).toBe('https://pt.tamadee.online');
    } finally {
      process.env = prev;
      resetEnvCacheForTest();
    }
  });
});

describe('sync merge rules', () => {
  it('accepts incoming when existing is missing or older', () => {
    const t1 = new Date('2026-12-11T10:00:00.000Z');
    const t2 = new Date('2026-12-11T10:05:00.000Z');
    expect(shouldAcceptIncoming(null, t1)).toBe(true);
    expect(shouldAcceptIncoming(t1, t2)).toBe(true);
    expect(shouldAcceptIncoming(t2, t1)).toBe(false);
  });

  it('detects closed task statuses', () => {
    expect(isClosedStatus('completed')).toBe(true);
    expect(isClosedStatus('cancelled')).toBe(true);
    expect(isClosedStatus('open')).toBe(false);
    expect(isClosedStatus('in_progress')).toBe(false);
  });
});

describe('boundary schemas', () => {
  it('normalizes email and validates 6-digit OTP', () => {
    expect(requestOtpSchema.parse({ email: '  User@Gmail.com ' })).toEqual({
      email: 'user@gmail.com',
    });
    expect(verifyOtpSchema.safeParse({ email: 'u@g.com', code: '12345' }).success).toBe(false);
    expect(verifyOtpSchema.safeParse({ email: 'u@g.com', code: '123456' }).success).toBe(true);
  });

  it('validates Flutter wire sync payload', () => {
    const parsed = syncRequestSchema.parse({
      lastSyncedAt: null,
      tasks: [
        {
          id: 'task-1',
          title: 'Test Task',
          description: null,
          scheduledDate: '2026-12-11',
          startMinutes: 540,
          endMinutes: 600,
          repeatRule: 'weekly_days',
          repeatEndDate: '2026-12-31',
          repeatWeekdays: '1,3,5',
          recurrenceGroupId: 'grp-1',
          personalTemplateId: 'tpl-raw1',
          reminderOffsetMinutes: 15,
          notificationId: 42,
          status: 'open',
          isCompleted: false,
          completedAt: null,
          createdAt: '2026-12-11T08:00:00.000Z',
          updatedAt: '2026-12-11T08:00:00.000Z',
          deletedAt: null,
        },
      ],
      notes: [
        {
          id: 'note-1',
          title: 'Quick Note',
          content: 'Hello',
          isPinned: true,
          colorIndex: 2,
          createdAt: '2026-12-11T08:00:00.000Z',
          updatedAt: '2026-12-11T08:00:00.000Z',
          deletedAt: null,
        },
      ],
    });
    expect(parsed.tasks).toHaveLength(1);
    expect(parsed.notes).toHaveLength(1);
  });
});
