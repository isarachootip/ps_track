import { prisma } from '@/lib/data/prisma';
import type { Role } from '@/lib/domain/auth-schemas';

export interface UserRecord {
  id: string;
  email: string;
  role: Role;
}

export interface RefreshSessionRecord {
  id: string;
  userId: string;
  tokenHash: string;
  expiresAt: Date;
  revokedAt: Date | null;
  user: UserRecord;
}

export interface AuthExchangeCodeRecord {
  id: string;
  userId: string;
  codeHash: string;
  expiresAt: Date;
  consumedAt: Date | null;
  user: UserRecord;
}

export async function upsertUserWithRole(
  email: string,
  role: Role,
): Promise<UserRecord> {
  return prisma.user.upsert({
    where: { email },
    create: { email, role },
    update: { role },
    select: { id: true, email: true, role: true },
  });
}

export async function createAuthExchangeCode(input: {
  userId: string;
  codeHash: string;
  expiresAt: Date;
}): Promise<void> {
  await prisma.authExchangeCode.create({ data: input });
}

export async function findAuthExchangeCodeByHash(
  codeHash: string,
): Promise<AuthExchangeCodeRecord | null> {
  return prisma.authExchangeCode.findUnique({
    where: { codeHash },
    include: {
      user: { select: { id: true, email: true, role: true } },
    },
  });
}

export async function consumeAuthExchangeCode(id: string): Promise<boolean> {
  const result = await prisma.authExchangeCode.updateMany({
    where: { id, consumedAt: null },
    data: { consumedAt: new Date() },
  });
  return result.count === 1;
}

export async function createRefreshSession(input: {
  userId: string;
  tokenHash: string;
  expiresAt: Date;
}): Promise<void> {
  await prisma.refreshSession.create({ data: input });
}

export async function findRefreshSessionByHash(
  tokenHash: string,
): Promise<RefreshSessionRecord | null> {
  return prisma.refreshSession.findUnique({
    where: { tokenHash },
    include: {
      user: { select: { id: true, email: true, role: true } },
    },
  });
}

export async function revokeRefreshSessionByHash(tokenHash: string): Promise<void> {
  await prisma.refreshSession.updateMany({
    where: { tokenHash, revokedAt: null },
    data: { revokedAt: new Date() },
  });
}
