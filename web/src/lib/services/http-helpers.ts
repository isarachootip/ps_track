import { NextRequest, NextResponse } from 'next/server';
import type { z } from 'zod';
import { AppError, toErrorResponse } from '@/lib/domain/errors';

export async function parseJsonBody<TSchema extends z.ZodTypeAny>(
  request: NextRequest,
  schema: TSchema,
): Promise<z.output<TSchema>> {
  let raw: unknown;
  try {
    raw = await request.json();
  } catch {
    throw new AppError(400, 'รูปแบบ JSON ไม่ถูกต้อง');
  }

  const parsed = schema.safeParse(raw);
  if (!parsed.success) {
    const firstIssue = parsed.error.issues[0];
    throw new AppError(400, firstIssue?.message ?? 'ข้อมูลที่ส่งมาไม่ถูกต้อง');
  }
  return parsed.data;
}

export function jsonError(err: unknown): NextResponse {
  if (!(err instanceof AppError)) {
    console.error('[API Error]', err);
  }
  const { status, message } = toErrorResponse(err);
  return NextResponse.json({ message }, { status });
}
