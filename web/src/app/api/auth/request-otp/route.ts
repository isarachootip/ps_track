import { NextRequest, NextResponse } from 'next/server';
import { requestOtpSchema } from '@/lib/domain/auth-schemas';
import { authService } from '@/lib/services/auth-service';
import { jsonError, parseJsonBody } from '@/lib/services/http-helpers';

export async function POST(request: NextRequest): Promise<NextResponse> {
  try {
    const body = await parseJsonBody(request, requestOtpSchema);
    await authService.requestOtp(body.email);
    return NextResponse.json({ ok: true, message: 'ส่งรหัส OTP ไปยังอีเมลแล้ว' });
  } catch (err) {
    return jsonError(err);
  }
}
