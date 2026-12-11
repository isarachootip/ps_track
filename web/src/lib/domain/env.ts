import { z } from 'zod';

const emptyToUndefined = (value: unknown): unknown => {
  if (typeof value !== 'string') return value;
  const trimmed = value.trim();
  return trimmed === '' ? undefined : trimmed;
};

const envSchema = z.object({
  DATABASE_URL: z.string().trim().min(1, 'DATABASE_URL is required'),
  JWT_SECRET: z.string().trim().min(32, 'JWT_SECRET must be at least 32 characters'),
  ADMIN_EMAIL: z
    .string()
    .trim()
    .email('ADMIN_EMAIL must be a valid email')
    .transform((v) => v.toLowerCase()),
  SMTP_HOST: z.preprocess(emptyToUndefined, z.string().default('smtp.gmail.com')),
  SMTP_PORT: z.preprocess(
    emptyToUndefined,
    z.coerce.number().int().positive().default(465),
  ),
  SMTP_USER: z.string().trim().min(1, 'SMTP_USER is required'),
  SMTP_PASS: z.string().trim().min(1, 'SMTP_PASS is required'),
  SMTP_FROM: z.preprocess(emptyToUndefined, z.string().optional()),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
});

export type AppEnv = z.infer<typeof envSchema>;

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
  cachedEnv = parsed.data;
  return cachedEnv;
}

export function resetEnvCacheForTest(): void {
  cachedEnv = null;
}
