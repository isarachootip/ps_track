import { prisma } from '@/lib/data/prisma';
import type { Role } from '@/lib/domain/auth-schemas';

export interface WhitelistEntry {
  id: string;
  email: string;
  role: Role;
  isActive: boolean;
  note: string | null;
  createdAt: Date;
  updatedAt: Date;
}

export async function ensureAdminsSeeded(adminEmails: string[]): Promise<void> {
  for (const rawEmail of adminEmails) {
    const normalized = rawEmail.trim().toLowerCase();
    if (!normalized) continue;

    await prisma.whitelistEmail.upsert({
      where: { email: normalized },
      create: {
        email: normalized,
        role: 'ADMIN',
        isActive: true,
        note: 'Primary Admin (ENV)',
      },
      update: {
        role: 'ADMIN',
        isActive: true,
      },
    });
  }
}

export async function findWhitelistByEmail(
  email: string,
): Promise<WhitelistEntry | null> {
  return prisma.whitelistEmail.findUnique({
    where: { email: email.trim().toLowerCase() },
  });
}

export async function listWhitelistEntries(): Promise<WhitelistEntry[]> {
  return prisma.whitelistEmail.findMany({
    orderBy: [{ role: 'desc' }, { createdAt: 'desc' }],
  });
}

export async function createWhitelistEntry(input: {
  email: string;
  role: Role;
  note?: string | null;
}): Promise<WhitelistEntry> {
  return prisma.whitelistEmail.create({
    data: {
      email: input.email.trim().toLowerCase(),
      role: input.role,
      isActive: true,
      note: input.note ?? null,
    },
  });
}

export async function updateWhitelistEntry(
  id: string,
  input: { role?: Role; isActive?: boolean; note?: string | null },
): Promise<WhitelistEntry> {
  return prisma.whitelistEmail.update({
    where: { id },
    data: input,
  });
}

export async function findWhitelistById(id: string): Promise<WhitelistEntry | null> {
  return prisma.whitelistEmail.findUnique({ where: { id } });
}

export async function deleteWhitelistEntry(id: string): Promise<void> {
  await prisma.whitelistEmail.delete({ where: { id } });
}
