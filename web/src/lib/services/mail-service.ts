import nodemailer from 'nodemailer';
import { getEnv } from '@/lib/domain/env';
import { AppError } from '@/lib/domain/errors';

const GMAIL_APP_PASSWORD_PATTERN = /^[a-zA-Z]{4}(?:[\s-]?[a-zA-Z]{4}){3}$/;
const SMTP_CONNECTION_ERROR_CODES = new Set([
  'ECONNECTION',
  'ETIMEDOUT',
  'ESOCKET',
  'ECONNREFUSED',
  'ENETUNREACH',
]);

interface SmtpErrorDetails {
  code?: string;
  responseCode?: number;
  command?: string;
  message?: string;
}

function extractSmtpErrorDetails(err: unknown): SmtpErrorDetails {
  if (typeof err !== 'object' || err === null) return {};
  const record = err as Record<string, unknown>;
  return {
    code: typeof record.code === 'string' ? record.code : undefined,
    responseCode: typeof record.responseCode === 'number' ? record.responseCode : undefined,
    command: typeof record.command === 'string' ? record.command : undefined,
    message: typeof record.message === 'string' ? record.message : undefined,
  };
}

export function normalizeSmtpPassword(host: string, rawPass: string): string {
  const trimmed = rawPass.trim();
  if (host.trim().toLowerCase() === 'smtp.gmail.com' && GMAIL_APP_PASSWORD_PATTERN.test(trimmed)) {
    return trimmed.replace(/[\s-]+/g, '');
  }
  return trimmed;
}

export function resolveSmtpFrom(smtpFrom: string | undefined, smtpUser: string): string {
  const trimmed = smtpFrom?.trim();
  return trimmed && trimmed.length > 0 ? trimmed : `Put & Track <${smtpUser}>`;
}

export function classifySmtpError(err: unknown): AppError {
  const { code, responseCode } = extractSmtpErrorDetails(err);

  if (code === 'EAUTH' || responseCode === 535 || responseCode === 534) {
    return new AppError(
      502,
      'ส่งอีเมล OTP ไม่สำเร็จ: ยืนยันตัวตน SMTP ไม่ผ่าน กรุณาตรวจสอบ SMTP_USER และ Google App Password 16 หลัก (ห้ามใช้รหัสผ่าน Gmail ปกติ)',
    );
  }

  if (code && SMTP_CONNECTION_ERROR_CODES.has(code)) {
    return new AppError(
      502,
      `ส่งอีเมล OTP ไม่สำเร็จ: เชื่อมต่อเซิร์ฟเวอร์ SMTP ไม่ได้ (${code}) กรุณาตรวจสอบพอร์ต SMTP_PORT (465 หรือ 587) และไฟร์วอลล์`,
    );
  }

  if (code === 'ENOTFOUND' || code === 'EAI_AGAIN') {
    return new AppError(
      502,
      'ส่งอีเมล OTP ไม่สำเร็จ: ไม่พบโฮสต์ SMTP_HOST กรุณาตรวจสอบค่า SMTP_HOST',
    );
  }

  if (code === 'EENVELOPE' || responseCode === 550 || responseCode === 553) {
    return new AppError(
      502,
      'ส่งอีเมล OTP ไม่สำเร็จ: ที่อยู่อีเมลผู้ส่งหรือผู้รับถูกปฏิเสธโดยเซิร์ฟเวอร์ SMTP (ตรวจสอบ SMTP_FROM)',
    );
  }

  const label = code ?? (responseCode ? `SMTP_${responseCode}` : 'SMTP_ERROR');
  return new AppError(502, `ส่งอีเมล OTP ไม่สำเร็จ: เซิร์ฟเวอร์เมลขัดข้อง (${label})`);
}

export async function sendOtpEmail(toEmail: string, code: string): Promise<void> {
  const env = getEnv();
  const secure = env.SMTP_PORT === 465;
  const pass = normalizeSmtpPassword(env.SMTP_HOST, env.SMTP_PASS);
  const from = resolveSmtpFrom(env.SMTP_FROM, env.SMTP_USER);

  const transporter = nodemailer.createTransport({
    host: env.SMTP_HOST,
    port: env.SMTP_PORT,
    secure,
    connectionTimeout: 15_000,
    greetingTimeout: 15_000,
    socketTimeout: 20_000,
    auth: {
      user: env.SMTP_USER,
      pass,
    },
  });

  try {
    await transporter.sendMail({
      from,
      to: toEmail,
      subject: `รหัส OTP สำหรับเข้าสู่ระบบ Put & Track: ${code}`,
      text: `รหัส OTP ของคุณคือ ${code}\nรหัสนี้มีอายุ 10 นาที กรุณาอย่าแชร์รหัสนี้ให้ผู้อื่น`,
      html: `
        <div style="font-family:sans-serif;max-width:440px;margin:0 auto;padding:24px;border:1px solid #e5e7eb;border-radius:12px;">
          <h2 style="margin:0 0 8px;color:#0f172a;">Put &amp; Track</h2>
          <p style="margin:0 0 16px;color:#475569;">ใช้รหัส OTP ด้านล่างเพื่อเข้าสู่ระบบ (มีอายุ 10 นาที)</p>
          <div style="font-size:32px;font-weight:700;letter-spacing:8px;text-align:center;padding:16px;background:#f8fafc;border-radius:10px;color:#0f172a;">
            ${code}
          </div>
          <p style="margin:16px 0 0;font-size:12px;color:#94a3b8;">หากคุณไม่ได้เป็นผู้ร้องขอรหัสนี้ สามารถละเว้นอีเมลนี้ได้ทันที</p>
        </div>
      `,
    });
  } catch (err) {
    const details = extractSmtpErrorDetails(err);
    console.error('[Mail Error]', {
      host: env.SMTP_HOST,
      port: env.SMTP_PORT,
      secure,
      code: details.code,
      responseCode: details.responseCode,
      command: details.command,
      message: details.message,
    });
    throw classifySmtpError(err);
  }
}
