import { randomBytes } from 'node:crypto';
import { and, eq, ne, sql } from 'drizzle-orm';
import { closeDb, db, schema } from '../src/db/index.js';
import { env } from '../src/env.js';
import { hashPassword, passwordIssues } from '../src/lib/auth.js';

async function seedAdmin(): Promise<void> {
  const email = env.ADMIN_EMAIL.trim().toLowerCase();
  const configured = env.ADMIN_PASSWORD.trim().length > 0;
  if (env.isProd && !configured) throw new Error('ADMIN_PASSWORD is required in production.');
  // Fixed prefix meets the shared password policy; the suffix contributes 96 random bits.
  const password = configured ? env.ADMIN_PASSWORD : `Aa1-${randomBytes(12).toString('base64url')}`;
  if (password.length > 128 || passwordIssues(password).length) {
    throw new Error('ADMIN_PASSWORD must be 10–128 characters with uppercase, lowercase, and a digit.');
  }
  const passwordHash = await hashPassword(password);
  await db.transaction(async (tx) => {
    await tx.execute(sql`SELECT pg_advisory_xact_lock(82747321)`);
    const [otherAdmin] = await tx.select({ id: schema.users.id }).from(schema.users)
      .where(and(eq(schema.users.role, 'SUPER_ADMIN'), ne(schema.users.email, email))).limit(1);
    if (otherAdmin) throw new Error('A SUPER_ADMIN already exists with a different email.');
    const now = new Date();
    const [admin] = await tx.insert(schema.users).values({
      email, name: env.ADMIN_NAME, passwordHash, role: 'SUPER_ADMIN',
      mustChangePassword: true, emailVerifiedAt: now,
    }).onConflictDoUpdate({
      target: schema.users.email,
      set: { name: env.ADMIN_NAME, passwordHash, mustChangePassword: true, updatedAt: now },
      setWhere: eq(schema.users.role, 'SUPER_ADMIN'),
    }).returning({ id: schema.users.id });
    if (!admin) throw new Error('ADMIN_EMAIL is already assigned to a non-admin account.');
    await tx.update(schema.sessions).set({ revokedAt: now }).where(eq(schema.sessions.userId, admin.id));
  });
  if (configured) {
    console.info(`SUPER_ADMIN provisioned: ${email}`);
  } else {
    const lines = ['SUPER_ADMIN provisioned', `Email: ${email}`, `One-time password: ${password}`];
    const width = Math.max(...lines.map((line) => line.length));
    console.info(`┌${'─'.repeat(width + 2)}┐\n${lines.map((line) => `│ ${line.padEnd(width)} │`).join('\n')}\n└${'─'.repeat(width + 2)}┘`);
  }
}

try {
  await seedAdmin();
} finally {
  await closeDb();
}
