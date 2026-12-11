import { prisma } from '@/lib/data/prisma';
import type { Role } from '@/lib/domain/auth-schemas';

export interface UserRecord {
  id: string;
  email: string;
  role: Role;
}

export interface OtpRecord {
  id: string;
  email: string;
  codeHash: string;
  expiresAt: Date;
  attempts: number;
  consumedAt: Date | null;
  createdAt: Date;
}

export interface RefreshSessionRecord {
  id: string;
  userId: string;
  tokenHash: string;
  expiresAt: Date;
  revokedAt: Date | null;
  user: UserRecord;
}

export async function countRecentOtps(email: string, since: Date): Promise<number> {
  return prisma.otpCode.count({
    where: {
      email,
      createdAt: { gte: since },
    },
  });
}

export async function createOtpRecord(input: {
  email: string;
  codeHash: string;
  expiresAt: Date;
}): Promise<OtpRecord> {
  return prisma.otpCode.create({ data: input });
}

export async function findLatestActiveOtp(email: string): Promise<OtpRecord | null> {
  return prisma.otpCode.findFirst({
    where: {
      email,
      consumedAt: null,
    },
    orderBy: { createdAt: 'desc' },
  });
}

export async function incrementOtpAttempts(id: string): Promise<void> {
  await prisma.otpCode.update({
    where: { id },
    data: { attempts: { increment: 1 } },
  });
}

export async function consumeOtpRecord(id: string): Promise<void> {
  await prisma.otpCode.update({
    where: { id },
    data: { consumedAt: new Date() },
  });
}

export async function deleteOtpRecord(id: string): Promise<void> {
  await prisma.otpCode.deleteMany({
    where: { id },
  });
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
