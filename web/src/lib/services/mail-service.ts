import nodemailer from 'nodemailer';
import { getEnv } from '@/lib/domain/env';

export async function sendOtpEmail(toEmail: string, code: string): Promise<void> {
  const env = getEnv();
  const transporter = nodemailer.createTransport({
    host: env.SMTP_HOST,
    port: env.SMTP_PORT,
    secure: env.SMTP_PORT === 465,
    auth: {
      user: env.SMTP_USER,
      pass: env.SMTP_PASS,
    },
  });

  const from = env.SMTP_FROM ?? `Put & Track <${env.SMTP_USER}>`;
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
}
