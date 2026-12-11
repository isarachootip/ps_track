import {
  createWhitelistEntry,
  deleteWhitelistEntry,
  ensureAdminSeeded,
  findWhitelistByEmail,
  findWhitelistById,
  listWhitelistEntries,
  updateWhitelistEntry,
  type WhitelistEntry,
} from '@/lib/data/whitelist-repo';
import type { Role } from '@/lib/domain/auth-schemas';
import { getEnv } from '@/lib/domain/env';
import { AppError } from '@/lib/domain/errors';

export async function getWhitelist(): Promise<WhitelistEntry[]> {
  await ensureAdminSeeded(getEnv().ADMIN_EMAIL);
  return listWhitelistEntries();
}

export async function addWhitelist(input: {
  email: string;
  role: Role;
  note?: string | null;
}): Promise<WhitelistEntry> {
  const existing = await findWhitelistByEmail(input.email);
  if (existing) {
    throw new AppError(409, 'อีเมลนี้อยู่ใน Whitelist อยู่แล้ว');
  }
  return createWhitelistEntry(input);
}

export async function editWhitelist(
  id: string,
  actorEmail: string,
  input: { role?: Role; isActive?: boolean; note?: string | null },
): Promise<WhitelistEntry> {
  const target = await findWhitelistById(id);
  if (!target) {
    throw new AppError(404, 'ไม่พบรายการ Whitelist');
  }

  const primaryAdmin = getEnv().ADMIN_EMAIL;
  const isProtected = target.email === primaryAdmin || target.email === actorEmail;
  if (isProtected && (input.isActive === false || input.role === 'USER')) {
    throw new AppError(400, 'ไม่สามารถปิดสิทธิ์หรือลดระดับผู้ดูแลระบบหลักได้');
  }

  return updateWhitelistEntry(id, input);
}

export async function removeWhitelist(id: string, actorEmail: string): Promise<void> {
  const target = await findWhitelistById(id);
  if (!target) {
    throw new AppError(404, 'ไม่พบรายการ Whitelist');
  }
  if (target.email === getEnv().ADMIN_EMAIL || target.email === actorEmail) {
    throw new AppError(400, 'ไม่สามารถลบผู้ดูแลระบบหลักออกจาก Whitelist ได้');
  }
  await deleteWhitelistEntry(id);
}
