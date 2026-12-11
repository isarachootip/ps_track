import { describe, expect, it } from 'vitest';
import {
  classifySmtpError,
  normalizeSmtpPassword,
  resolveSmtpFrom,
} from '@/lib/services/mail-service';
import { getEnv, resetEnvCacheForTest } from '@/lib/domain/env';

describe('mail-service helpers', () => {
  it('strips spaces and hyphens from 16-letter Gmail App Password', () => {
    expect(normalizeSmtpPassword('smtp.gmail.com', 'abcd efgh ijkl mnop')).toBe(
      'abcdefghijklmnop',
    );
    expect(normalizeSmtpPassword('smtp.gmail.com', 'abcd-efgh-ijkl-mnop')).toBe(
      'abcdefghijklmnop',
    );
    expect(normalizeSmtpPassword('smtp.gmail.com', '  abcdefghijklmnop  ')).toBe(
      'abcdefghijklmnop',
    );
  });

  it('preserves non-Gmail SMTP passwords except outer whitespace', () => {
    expect(normalizeSmtpPassword('smtp.mailgun.org', '  my-pass-with-dashes  ')).toBe(
      'my-pass-with-dashes',
    );
  });

  it('falls back to SMTP_USER when SMTP_FROM is empty or whitespace', () => {
    expect(resolveSmtpFrom(undefined, 'bot@gmail.com')).toBe('Put & Track <bot@gmail.com>');
    expect(resolveSmtpFrom('   ', 'bot@gmail.com')).toBe('Put & Track <bot@gmail.com>');
    expect(resolveSmtpFrom('  Custom <a@b.com>  ', 'bot@gmail.com')).toBe(
      'Custom <a@b.com>',
    );
  });

  it('maps SMTP auth errors to 502 with clear Thai guidance', () => {
    const err = classifySmtpError({
      code: 'EAUTH',
      responseCode: 535,
      message: '535-5.7.8 Username and Password not accepted',
    });
    expect(err.statusCode).toBe(502);
    expect(err.message).toContain('App Password');
  });

  it('maps SMTP connection/timeout errors to 502 with error code', () => {
    const err = classifySmtpError({ code: 'ETIMEDOUT', message: 'Connection timeout' });
    expect(err.statusCode).toBe(502);
    expect(err.message).toContain('ETIMEDOUT');
  });

  it('maps SMTP host lookup and envelope errors to 502', () => {
    expect(classifySmtpError({ code: 'ENOTFOUND' }).message).toContain('SMTP_HOST');
    expect(classifySmtpError({ code: 'EENVELOPE', responseCode: 550 }).message).toContain(
      'SMTP_FROM',
    );
  });
});

describe('env parsing resilience', () => {
  it('trims values and treats blank optional/default SMTP vars as unset', () => {
    const prev = { ...process.env };
    try {
      process.env.DATABASE_URL = ' postgresql://user:pass@localhost:5432/db ';
      process.env.JWT_SECRET = ' 12345678901234567890123456789012 ';
      process.env.ADMIN_EMAIL = '  Admin@Gmail.com  ';
      process.env.SMTP_HOST = '   ';
      process.env.SMTP_PORT = '';
      process.env.SMTP_USER = ' sender@gmail.com ';
      process.env.SMTP_PASS = ' abcd efgh ijkl mnop ';
      process.env.SMTP_FROM = '   ';
      resetEnvCacheForTest();

      const env = getEnv();
      expect(env.ADMIN_EMAIL).toBe('admin@gmail.com');
      expect(env.SMTP_HOST).toBe('smtp.gmail.com');
      expect(env.SMTP_PORT).toBe(465);
      expect(env.SMTP_USER).toBe('sender@gmail.com');
      expect(env.SMTP_FROM).toBeUndefined();
    } finally {
      process.env = prev;
      resetEnvCacheForTest();
    }
  });
});
