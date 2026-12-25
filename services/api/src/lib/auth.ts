import '@fastify/cookie';
import argon2 from 'argon2';
import { and, eq, isNull, gt } from 'drizzle-orm';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { db, schema } from '../db/index.js';
import { env } from '../env.js';
import { HttpError } from './http.js';
import { hasRole, type Role } from './rbac.js';
import { hashIp, randomToken, sha256 } from './security.js';

const SESSION_DAYS = 30;
export const SESSION_COOKIE = 'inso_session';

export interface AuthUser {
  id: string;
  email: string;
  name: string;
  role: Role;
  locale: string;
  theme: string;
  mustChangePassword: boolean;
  emailVerified: boolean;
  suspended: boolean;
  planId: string | null;
  planExpiresAt: string | null;
  totpEnabled: boolean;
  aiVisionOptIn: boolean;
  sessionId: string;
}

export async function hashPassword(password: string): Promise<string> {
  return argon2.hash(password, { type: argon2.argon2id, memoryCost: 19456, timeCost: 2, parallelism: 1 });
}

export async function verifyPassword(hash: string, password: string): Promise<boolean> {
  try {
    return await argon2.verify(hash, password);
  } catch {
    return false;
  }
}

export function passwordIssues(password: string): string[] {
  const issues: string[] = [];
  if (password.length < 10) issues.push('length');
  if (!/[a-z]/.test(password) || !/[A-Z]/.test(password)) issues.push('mixed_case');
  if (!/\d/.test(password)) issues.push('digit');
  return issues;
}

export async function createSession(userId: string, req: FastifyRequest, reply: FastifyReply, transport: 'cookie' | 'bearer'): Promise<string> {
  const token = randomToken(32);
  const expires = new Date(Date.now() + SESSION_DAYS * 86400_000);
  await db.insert(schema.sessions).values({
    userId,
    tokenHash: sha256(token),
    userAgent: String(req.headers['user-agent'] ?? '').slice(0, 300),
    ipHash: hashIp(req.ip, env.SESSION_SECRET),
    expiresAt: expires,
  });
  if (transport === 'cookie') reply.setCookie(SESSION_COOKIE, token, {
    httpOnly: true,
    sameSite: 'lax',
    secure: env.isProd,
    path: '/',
    expires,
  });
  return token;
}

export async function revokeSessionToken(token: string): Promise<void> {
  await db.update(schema.sessions).set({ revokedAt: new Date() }).where(eq(schema.sessions.tokenHash, sha256(token)));
}

export function readSessionToken(req: FastifyRequest): string | null {
  const header = req.headers.authorization;
  if (header?.toLowerCase().startsWith('bearer ')) return header.slice(7).trim();
  const cookie = req.cookies?.[SESSION_COOKIE];
  return cookie || null;
}

export async function loadUser(req: FastifyRequest): Promise<AuthUser | null> {
  const token = readSessionToken(req);
  if (!token) return null;
  const rows = await db
    .select({ session: schema.sessions, user: schema.users })
    .from(schema.sessions)
    .innerJoin(schema.users, eq(schema.users.id, schema.sessions.userId))
    .where(and(
      eq(schema.sessions.tokenHash, sha256(token)),
      isNull(schema.sessions.revokedAt),
      gt(schema.sessions.expiresAt, new Date()),
    ))
    .limit(1);
  const row = rows[0];
  if (!row) return null;
  if (row.user.suspendedAt) return null;
  await db.update(schema.sessions).set({ lastSeenAt: new Date() }).where(eq(schema.sessions.id, row.session.id));
  return {
    id: row.user.id,
    email: row.user.email,
    name: row.user.name,
    role: row.user.role as Role,
    locale: row.user.locale,
    theme: row.user.theme,
    mustChangePassword: row.user.mustChangePassword,
    emailVerified: Boolean(row.user.emailVerifiedAt),
    suspended: Boolean(row.user.suspendedAt),
    planId: row.user.planId,
    planExpiresAt: row.user.planExpiresAt?.toISOString() ?? null,
    totpEnabled: row.user.totpEnabled,
    aiVisionOptIn: row.user.aiVisionOptIn,
    sessionId: row.session.id,
  };
}

export function requireUser(user: AuthUser | null): AuthUser {
  if (!user) throw new HttpError(401, 'UNAUTHENTICATED');
  return user;
}

export function requireRoles(user: AuthUser | null, allowed: readonly Role[]): AuthUser {
  const current = requireUser(user);
  if (current.mustChangePassword) throw new HttpError(403, 'PASSWORD_CHANGE_REQUIRED');
  if (!hasRole(current.role, allowed)) throw new HttpError(403, 'FORBIDDEN');
  return current;
}

export function publicUser(user: AuthUser) {
  return {
    id: user.id,
    email: user.email,
    name: user.name,
    role: user.role,
    locale: user.locale,
    theme: user.theme,
    mustChangePassword: user.mustChangePassword,
    emailVerified: user.emailVerified,
    planId: user.planId,
    planExpiresAt: user.planExpiresAt,
    totpEnabled: user.totpEnabled,
    aiVisionOptIn: user.aiVisionOptIn,
  };
}
