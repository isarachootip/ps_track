import { NextResponse } from 'next/server';

export async function POST(): Promise<NextResponse> {
  return NextResponse.json(
    { message: 'ระบบเปลี่ยนไปใช้การเข้าสู่ระบบด้วย Google แล้ว กรุณาอัปเดตแอปหรือรีเฟรชหน้าเว็บ' },
    { status: 410 },
  );
}
