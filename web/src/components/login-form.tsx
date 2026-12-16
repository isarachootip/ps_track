'use client';

import { useState } from 'react';
import { Loader2, ShieldCheck } from 'lucide-react';

const ERROR_MESSAGES: Record<string, string> = {
  not_whitelisted: 'บัญชี Google นี้ไม่ได้รับอนุญาตให้เข้าใช้งานระบบ (ไม่อยู่ใน Whitelist)',
  cancelled: 'ยกเลิกการเข้าสู่ระบบด้วย Google แล้ว',
  invalid_state: 'คำขอเข้าสู่ระบบหมดอายุหรือไม่ถูกต้อง กรุณากดลองใหม่อีกครั้ง',
  oauth_not_configured: 'ยังไม่ได้ตั้งค่า GOOGLE_CLIENT_ID / GOOGLE_CLIENT_SECRET บนเซิร์ฟเวอร์',
  oauth_failed: 'ไม่สามารถเข้าสู่ระบบด้วย Google ได้ กรุณาลองใหม่อีกครั้ง',
};

interface LoginFormProps {
  initialErrorCode: string | null;
}

export function LoginForm({ initialErrorCode }: LoginFormProps) {
  const [loading, setLoading] = useState(false);
  const errorMessage = initialErrorCode
    ? (ERROR_MESSAGES[initialErrorCode] ?? ERROR_MESSAGES.oauth_failed)
    : null;

  function handleGoogleSignIn() {
    setLoading(true);
    window.location.href = '/api/auth/google/start?platform=web';
  }

  return (
    <div className="w-full max-w-md rounded-2xl border border-slate-200 bg-white p-6 shadow-sm sm:p-8">
      <div className="mb-6 flex items-center gap-3">
        <img src="/icon-192.png" alt="Put & Track" className="h-12 w-12 rounded-xl" />
        <div>
          <h1 className="text-xl font-bold text-slate-900">Put &amp; Track</h1>
          <p className="text-sm text-slate-500">เข้าสู่ระบบด้วยบัญชี Google (เฉพาะ Whitelist)</p>
        </div>
      </div>

      {errorMessage && (
        <div className="mb-5 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
          {errorMessage}
        </div>
      )}

      <button
        type="button"
        onClick={handleGoogleSignIn}
        disabled={loading}
        className="flex min-h-12 w-full items-center justify-center gap-3 rounded-xl border border-slate-300 bg-white px-4 py-3 text-base font-semibold text-slate-800 shadow-xs transition hover:bg-slate-50 active:scale-[0.99] disabled:opacity-60 sm:text-sm"
      >
        {loading ? (
          <Loader2 className="h-5 w-5 animate-spin text-sky-600" />
        ) : (
          <GoogleMark />
        )}
        เข้าสู่ระบบด้วย Google
      </button>

      <div className="mt-5 flex items-center justify-center gap-1.5 text-xs text-slate-400">
        <ShieldCheck className="h-4 w-4" />
        <span>อนุญาตเฉพาะบัญชี Gmail ที่ได้รับสิทธิ์เท่านั้น</span>
      </div>
    </div>
  );
}

function GoogleMark() {
  return (
    <svg className="h-5 w-5" viewBox="0 0 24 24" aria-hidden="true">
      <path
        fill="#4285F4"
        d="M23.49 12.27c0-.79-.07-1.54-.2-2.27H12v4.51h6.47a5.54 5.54 0 0 1-2.4 3.64v3.02h3.88c2.27-2.09 3.54-5.17 3.54-8.9z"
      />
      <path
        fill="#34A853"
        d="M12 24c3.24 0 5.95-1.07 7.94-2.9l-3.88-3.02c-1.08.72-2.46 1.15-4.06 1.15-3.12 0-5.77-2.11-6.72-4.95H1.28v3.12A12 12 0 0 0 12 24z"
      />
      <path
        fill="#FBBC05"
        d="M5.28 14.28A7.2 7.2 0 0 1 4.9 12c0-.79.14-1.56.38-2.28V6.6H1.28A12 12 0 0 0 0 12c0 1.94.46 3.77 1.28 5.4l4-3.12z"
      />
      <path
        fill="#EA4335"
        d="M12 4.77c1.76 0 3.34.61 4.58 1.8l3.44-3.44C17.95 1.19 15.24 0 12 0A12 12 0 0 0 1.28 6.6l4 3.12c.95-2.84 3.6-4.95 6.72-4.95z"
      />
    </svg>
  );
}
