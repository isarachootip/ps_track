import { z } from 'zod';

export const normalizedEmailSchema = z
  .string()
  .trim()
  .min(3, 'กรุณากรอกอีเมล')
  .email('รูปแบบอีเมลไม่ถูกต้อง')
  .transform((value) => value.toLowerCase());

export const userRoleSchema = z.enum(['USER', 'ADMIN']);
export type Role = z.infer<typeof userRoleSchema>;

export const oauthPlatformSchema = z.enum(['web', 'mobile']);
export type OAuthPlatform = z.infer<typeof oauthPlatformSchema>;

export const googleExchangeSchema = z.object({
  code: z.string().trim().min(16, 'รหัสยืนยันไม่ถูกต้อง'),
});

export const requestOtpSchema = z.object({
  email: normalizedEmailSchema,
});

export const verifyOtpSchema = z.object({
  email: normalizedEmailSchema,
  code: z
    .string()
    .trim()
    .regex(/^\d{6}$/, 'รหัส OTP ต้องเป็นตัวเลข 6 หลัก'),
});

export const refreshSessionSchema = z.object({
  refreshToken: z.string().min(16, 'Refresh token ไม่ถูกต้อง'),
});

export const logoutSchema = z.object({
  refreshToken: z.string().min(1).optional(),
});

export const createWhitelistSchema = z.object({
  email: normalizedEmailSchema,
  role: userRoleSchema.default('USER'),
  note: z.string().trim().max(200).optional().nullable(),
});

export const updateWhitelistSchema = z.object({
  role: userRoleSchema.optional(),
  isActive: z.boolean().optional(),
  note: z.string().trim().max(200).optional().nullable(),
});

export interface AuthUserPayload {
  id: string;
  email: string;
  role: Role;
}

export interface SessionTokensResponse {
  accessToken: string;
  refreshToken: string;
  user: {
    email: string;
    role: Role;
  };
}
