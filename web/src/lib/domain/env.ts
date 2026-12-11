import { z } from 'zod';

function cleanEnvString(value: unknown): unknown {
  if (typeof value !== 'string') return value;
  const trimmed = value.trim();
  if (
    (trimmed.startsWith('"') && trimmed.endsWith('"')) ||
    (trimmed.startsWith("'") && trimmed.endsWith("'"))
  ) {
    return trimmed.slice(1, -1).trim();
  }
  return trimmed;
}

function emptyToUndefined(value: unknown): unknown {
  const cleaned = cleanEnvString(value);
  return cleaned === '' ? undefined : cleaned;
}

const singleEmailSchema = z.string().email();

export function parseAdminEmailList(raw: string): string[] {
  const parts = raw
    .split(/[\s,;]+/)
    .map((entry) => entry.trim().toLowerCase())
    .filter((entry) => entry.length > 0);
  return Array.from(new Set(parts));
}

const envSchema = z.object({
  DATABASE_URL: z.preprocess(
    cleanEnvString,
    z.string().min(1, 'DATABASE_URL is required'),
  ),
  JWT_SECRET: z.preprocess(
    cleanEnvString,
    z.string().min(32, 'JWT_SECRET must be at least 32 characters'),
  ),
  ADMIN_EMAIL: z.preprocess(
    cleanEnvString,
    z
      .string()
      .min(1, 'ADMIN_EMAIL is required')
      .transform(parseAdminEmailList)
      .refine((list) => list.length > 0, 'ADMIN_EMAIL must contain at least one email')
      .refine(
        (list) => list.every((email) => singleEmailSchema.safeParse(email).success),
        'ADMIN_EMAIL contains an invalid email address',
      ),
  ),
  GOOGLE_CLIENT_ID: z.preprocess(
    cleanEnvString,
    z.string().min(1, 'GOOGLE_CLIENT_ID is required'),
  ),
  GOOGLE_CLIENT_SECRET: z.preprocess(
    cleanEnvString,
    z.string().min(1, 'GOOGLE_CLIENT_SECRET is required'),
  ),
  NEXT_PUBLIC_APP_URL: z.preprocess(
    emptyToUndefined,
    z
      .string()
      .url('NEXT_PUBLIC_APP_URL must be a valid URL')
      .default('https://pt.tamadee.online')
      .transform((url) => url.replace(/\/+$/, '')),
  ),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
});

export interface AppEnv {
  DATABASE_URL: string;
  JWT_SECRET: string;
  ADMIN_EMAILS: string[];
  GOOGLE_CLIENT_ID: string;
  GOOGLE_CLIENT_SECRET: string;
  APP_URL: string;
  NODE_ENV: 'development' | 'test' | 'production';
}

let cachedEnv: AppEnv | null = null;

export function getEnv(): AppEnv {
  if (cachedEnv) return cachedEnv;
  const parsed = envSchema.safeParse(process.env);
  if (!parsed.success) {
    const details = parsed.error.issues
      .map((i) => `${i.path.join('.')}: ${i.message}`)
      .join('; ');
    throw new Error(`Invalid environment configuration: ${details}`);
  }
  cachedEnv = {
    DATABASE_URL: parsed.data.DATABASE_URL,
    JWT_SECRET: parsed.data.JWT_SECRET,
    ADMIN_EMAILS: parsed.data.ADMIN_EMAIL,
    GOOGLE_CLIENT_ID: parsed.data.GOOGLE_CLIENT_ID,
    GOOGLE_CLIENT_SECRET: parsed.data.GOOGLE_CLIENT_SECRET,
    APP_URL: parsed.data.NEXT_PUBLIC_APP_URL,
    NODE_ENV: parsed.data.NODE_ENV,
  };
  return cachedEnv;
}

export function resetEnvCacheForTest(): void {
  cachedEnv = null;
}
