import { config } from 'dotenv';
import path from 'node:path';
import { z } from 'zod';

const candidates = [
  path.resolve(process.cwd(), '.env'),
  path.resolve(process.cwd(), '../../.env'),
];
for (const file of candidates) config({ path: file });

const schema = z.object({
  DATABASE_URL: z.string().min(1),
  SESSION_SECRET: z.string().min(32),
  APP_BASE_URL: z.string().url(),
  API_BASE_URL: z.string().url(),
  ALLOWED_ORIGINS: z.string().min(1),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(8787),
  ADMIN_EMAIL: z.string().email().default('admin@example.test'),
  ADMIN_PASSWORD: z.string().optional().default(''),
  ADMIN_NAME: z.string().min(1).default('Super Admin'),
  AI_PROVIDER: z.enum(['openai-compatible', 'gemini', 'anthropic']).default('openai-compatible'),
  AI_BASE_URL: z.string().optional().default(''),
  AI_API_KEY: z.string().optional().default(''),
  AI_MODEL: z.string().min(1).default('gpt-4o-mini'),
  AI_VISION_MODEL: z.string().min(1).default('gpt-4o-mini'),
  STORAGE_DRIVER: z.enum(['local', 's3']).default('local'),
  STORAGE_LOCAL_DIR: z.string().optional().default(''),
  S3_ENDPOINT: z.string().optional().default(''),
  S3_BUCKET: z.string().optional().default(''),
  S3_ACCESS_KEY: z.string().optional().default(''),
  S3_SECRET_KEY: z.string().optional().default(''),
  S3_REGION: z.string().optional().default('auto'),
  EMAIL_DRIVER: z.enum(['console', 'smtp', 'resend']).default('console'),
  // Temporary launch switch: auto-verify new accounts while email delivery is not configured.
  AUTO_VERIFY_EMAIL: z.enum(['true', 'false']).default('false').transform((v) => v === 'true'),
  SMTP_URL: z.string().optional().default(''),
  RESEND_API_KEY: z.string().optional().default(''),
  EMAIL_FROM: z.string().min(1).default('INSO Forge <noreply@localhost>'),
  BILLING_DRIVER: z.enum(['manual', 'stripe']).default('manual'),
  STRIPE_SECRET_KEY: z.string().optional().default(''),
  STRIPE_WEBHOOK_SECRET: z.string().optional().default(''),
  OAUTH_GOOGLE_CLIENT_ID: z.string().optional().default(''),
  OAUTH_GOOGLE_CLIENT_SECRET: z.string().optional().default(''),
});

const parsed = schema.safeParse(process.env);
if (!parsed.success) {
  const issues = parsed.error.issues.map((i) => `${i.path.join('.')}: ${i.message}`).join('\n');
  throw new Error(`Invalid environment\n${issues}`);
}

export const env = {
  ...parsed.data,
  allowedOrigins: parsed.data.ALLOWED_ORIGINS.split(',').map((s) => s.trim()).filter(Boolean),
  isProd: parsed.data.NODE_ENV === 'production',
};

export type AppEnv = typeof env;
