import { NextResponse } from 'next/server';
import { prisma } from '@/lib/data/prisma';

export async function GET(): Promise<NextResponse> {
  try {
    await prisma.$queryRaw`SELECT 1`;
    return NextResponse.json({ ok: true, db: 'connected', time: new Date().toISOString() });
  } catch (err) {
    console.error('[Healthcheck]', err);
    return NextResponse.json(
      { ok: false, db: 'disconnected' },
      { status: 503 },
    );
  }
}
