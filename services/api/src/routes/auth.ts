import { and, eq, gt, isNull } from 'drizzle-orm';
import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { env } from '../env.js';
import { createSession, hashPassword, loadUser, publicUser, readSessionToken, requireUser, revokeSessionToken, SESSION_COOKIE, verifyPassword } from '../lib/auth.js';
import { createEmail } from '../lib/email.js';
import { HttpError } from '../lib/http.js';
import { randomToken, sha256 } from '../lib/security.js';
import { exportExamSessions } from '../lib/student-exams.js';

const email = z.string().trim().email().max(254).transform((s) => s.toLowerCase());
const secret = z.string().min(1).max(128);
const password = secret.min(10).regex(/[a-z]/).regex(/[A-Z]/).regex(/\d/);
const locale = z.enum(['en', 'ar']).default('en');
const token = z.string().regex(/^[a-zA-Z0-9_-]{43}$/);
const credentials = z.object({ email, password: secret, transport: z.enum(['cookie', 'bearer']).default('cookie') });
const registration = credentials.extend({ name: z.string().trim().min(1).max(100), password, locale });
const tokenTable = schema.emailTokens;
const emailAdapter = createEmail();

async function issueEmail(user: Pick<typeof schema.users.$inferSelect, 'id' | 'email' | 'locale'>, reset: boolean) {
  const value = randomToken();
  await db.insert(tokenTable).values({ userId: user.id, purpose: reset ? 'RESET' : 'VERIFY', tokenHash: sha256(value), expiresAt: new Date(Date.now() + (reset ? 30 : 1440) * 60_000) });
  const link = new URL(reset ? '/reset-password' : '/verify-email', env.APP_BASE_URL);
  link.hash = new URLSearchParams({ token: value }).toString();
  const ar = user.locale === 'ar';
  const subject = reset ? (ar ? 'إعادة تعيين كلمة المرور' : 'Reset your password') : (ar ? 'تأكيد البريد الإلكتروني' : 'Verify your email address');
  await emailAdapter.send({ to: user.email, subject: `INSO Forge · ${subject}`, text: `${subject}\n\n${link}` });
}

export async function authRoutes(app: FastifyInstance): Promise<void> {
  const dummyHash = await hashPassword(randomToken());
  app.post('/register', async (request, reply) => {
    const body = registration.parse(request.body);
    const [settings] = await db.select({ open: schema.siteSettings.registrationOpen }).from(schema.siteSettings).limit(1);
    if (settings?.open === false) throw new HttpError(403, 'REGISTRATION_CLOSED');
    const [user] = await db.insert(schema.users).values({ email: body.email, name: body.name, locale: body.locale, passwordHash: await hashPassword(body.password), emailVerifiedAt: env.AUTO_VERIFY_EMAIL ? new Date() : null })
      .onConflictDoNothing({ target: schema.users.email }).returning();
    if (user && !env.AUTO_VERIFY_EMAIL) {
      try { await issueEmail(user, false); }
      catch { request.log.warn('Email verification delivery failed'); }
    }
    return reply.code(202).send({ accepted: true });
  });
  app.post('/login', async (request, reply) => {
    const body = credentials.parse(request.body);
    if (body.transport === 'bearer' && request.headers.origin) throw new HttpError(400, 'BROWSER_REQUIRES_COOKIE');
    const [user] = await db.select().from(schema.users).where(eq(schema.users.email, body.email));
    const valid = await verifyPassword(user?.passwordHash ?? dummyHash, body.password);
    if (!user || !valid || user.suspendedAt) throw new HttpError(401, 'INVALID_CREDENTIALS');
    if (!user.emailVerifiedAt) throw new HttpError(403, 'EMAIL_VERIFICATION_REQUIRED');
    const oldToken = readSessionToken(request);
    if (oldToken) await revokeSessionToken(oldToken);
    const value = await createSession(user.id, request, reply, body.transport);
    return body.transport === 'bearer' ? { token: value } : { authenticated: true };
  });
  app.get('/me', async (request) => publicUser(requireUser(await loadUser(request))));
  app.post('/logout', async (request, reply) => {
    const value = readSessionToken(request);
    if (value) await revokeSessionToken(value);
    return reply.clearCookie(SESSION_COOKIE, { path: '/', secure: env.isProd, sameSite: 'lax', httpOnly: true }).code(204).send();
  });
  app.post('/forgot-password', async (request, reply) => {
    const body = z.object({ email }).parse(request.body);
    const [user] = await db.select().from(schema.users).where(eq(schema.users.email, body.email));
    if (user && !user.suspendedAt) {
      try { await issueEmail(user, Boolean(user.emailVerifiedAt)); }
      catch { request.log.warn('Account recovery email delivery failed'); }
    }
    return reply.code(202).send({ accepted: true });
  });
  app.post('/verify-email', async (request, reply) => {
    const body = z.object({ token }).parse(request.body);
    await db.transaction(async (tx) => {
      const now = new Date();
      const [entry] = await tx.update(tokenTable).set({ usedAt: now }).where(and(eq(tokenTable.tokenHash, sha256(body.token)), eq(tokenTable.purpose, 'VERIFY'), isNull(tokenTable.usedAt), gt(tokenTable.expiresAt, now))).returning({ userId: tokenTable.userId });
      if (!entry) throw new HttpError(400, 'INVALID_OR_EXPIRED_TOKEN');
      await tx.update(schema.users).set({ emailVerifiedAt: now, updatedAt: now }).where(eq(schema.users.id, entry.userId));
    });
    return reply.code(204).send();
  });
  app.post('/reset-password', async (request, reply) => {
    const body = z.object({ token, password }).parse(request.body);
    const passwordHash = await hashPassword(body.password);
    await db.transaction(async (tx) => {
      const now = new Date();
      const [entry] = await tx.select().from(tokenTable).where(and(eq(tokenTable.tokenHash, sha256(body.token)), eq(tokenTable.purpose, 'RESET'), isNull(tokenTable.usedAt), gt(tokenTable.expiresAt, now)));
      if (!entry) throw new HttpError(400, 'INVALID_OR_EXPIRED_TOKEN');
      // Lock parent before claiming the token so two tokens for one account cannot deadlock.
      await tx.select({ id: schema.users.id }).from(schema.users).where(eq(schema.users.id, entry.userId)).for('update');
      const [used] = await tx.update(tokenTable).set({ usedAt: now }).where(and(eq(tokenTable.id, entry.id), isNull(tokenTable.usedAt), gt(tokenTable.expiresAt, new Date()))).returning({ id: tokenTable.id });
      if (!used) throw new HttpError(400, 'INVALID_OR_EXPIRED_TOKEN');
      await tx.update(schema.users).set({ passwordHash, updatedAt: now, mustChangePassword: false }).where(eq(schema.users.id, entry.userId));
      await tx.update(tokenTable).set({ usedAt: now }).where(and(eq(tokenTable.userId, entry.userId), eq(tokenTable.purpose, 'RESET'), isNull(tokenTable.usedAt)));
      await tx.update(schema.sessions).set({ revokedAt: now }).where(eq(schema.sessions.userId, entry.userId));
    });
    return reply.code(204).send();
  });
  app.post('/change-password', async (request, reply) => {
    const user = requireUser(await loadUser(request));
    const body = z.object({ currentPassword: secret, password }).parse(request.body);
    const [account] = await db.select({ hash: schema.users.passwordHash }).from(schema.users).where(eq(schema.users.id, user.id));
    if (!account || !await verifyPassword(account.hash, body.currentPassword)) throw new HttpError(403, 'INVALID_CREDENTIALS');
    if (body.currentPassword === body.password) throw new HttpError(400, 'PASSWORD_MUST_CHANGE');
    const passwordHash = await hashPassword(body.password);
    await db.transaction(async (tx) => {
      const now = new Date();
      const [changed] = await tx.update(schema.users).set({ passwordHash, updatedAt: now, mustChangePassword: false }).where(and(eq(schema.users.id, user.id), eq(schema.users.passwordHash, account.hash))).returning({ id: schema.users.id });
      if (!changed) throw new HttpError(409, 'PASSWORD_ALREADY_CHANGED');
      await tx.update(tokenTable).set({ usedAt: now }).where(and(eq(tokenTable.userId, user.id), eq(tokenTable.purpose, 'RESET'), isNull(tokenTable.usedAt)));
      await tx.update(schema.sessions).set({ revokedAt: now }).where(eq(schema.sessions.userId, user.id));
    });
    return reply.clearCookie(SESSION_COOKIE, { path: '/', secure: env.isProd, sameSite: 'lax', httpOnly: true }).code(204).send();
  });
  app.get('/sessions', async (request) => {
    const user = requireUser(await loadUser(request));
    const sessions = schema.sessions;
    const rows = await db.select({ id: sessions.id, startedAt: sessions.createdAt, lastSeenAt: sessions.lastSeenAt, expiresAt: sessions.expiresAt, userAgent: sessions.userAgent }).from(sessions).where(and(eq(sessions.userId, user.id), isNull(sessions.revokedAt), gt(sessions.expiresAt, new Date())));
    return rows.map((row) => ({ ...row, current: row.id === user.sessionId }));
  });
  app.delete('/sessions/:id', async (request, reply) => {
    const user = requireUser(await loadUser(request));
    const { id } = z.object({ id: z.string().uuid() }).parse(request.params);
    await db.update(schema.sessions).set({ revokedAt: new Date() }).where(and(eq(schema.sessions.userId, user.id), eq(schema.sessions.id, id)));
    return reply.code(204).send();
  });
  app.get('/export', async (request, reply) => {
    const user = requireUser(await loadUser(request));
    z.object({}).strict().parse(request.query);
    const { users, sessions, lessonProgress, problemAttempts, problemHintViews, mistakeVault,
      spacedRepetitionItems, notes, bookmarks, labSessions, studyEvents, cohorts, cohortMembers,
      couponRedemptions, aiConversations, aiMessages, aiUsageLogs } = schema;
    const [account] = await db.select({ createdAt: users.createdAt, updatedAt: users.updatedAt })
      .from(users).where(eq(users.id, user.id));
    const sessionHistory = await db.select({ id: sessions.id, createdAt: sessions.createdAt,
      lastSeenAt: sessions.lastSeenAt, expiresAt: sessions.expiresAt, revokedAt: sessions.revokedAt,
      userAgent: sessions.userAgent }).from(sessions).where(eq(sessions.userId, user.id));
    const progress = await db.select().from(lessonProgress).where(eq(lessonProgress.userId, user.id));
    const attempts = await db.select().from(problemAttempts).where(eq(problemAttempts.userId, user.id));
    const hints = await db.select().from(problemHintViews).where(eq(problemHintViews.userId, user.id));
    const mistakes = await db.select().from(mistakeVault).where(eq(mistakeVault.userId, user.id));
    const reviews = await db.select().from(spacedRepetitionItems).where(eq(spacedRepetitionItems.userId, user.id));
    const savedNotes = await db.select().from(notes).where(eq(notes.userId, user.id));
    const savedBookmarks = await db.select().from(bookmarks).where(eq(bookmarks.userId, user.id));
    const labs = await db.select().from(labSessions).where(eq(labSessions.userId, user.id));
    const exams = await exportExamSessions(user.id);
    const study = await db.select().from(studyEvents).where(eq(studyEvents.userId, user.id));
    const ownedCohorts = await db.select({ id: cohorts.id, name: cohorts.name, createdAt: cohorts.createdAt })
      .from(cohorts).where(eq(cohorts.ownerId, user.id));
    const memberships = await db.select().from(cohortMembers).where(eq(cohortMembers.userId, user.id));
    const redemptions = await db.select().from(couponRedemptions).where(eq(couponRedemptions.userId, user.id));
    const conversations = await db.select().from(aiConversations).where(eq(aiConversations.userId, user.id));
    const messages = await db.select({ message: aiMessages, feedback: aiUsageLogs.feedback }).from(aiMessages)
      .innerJoin(aiConversations, eq(aiMessages.conversationId, aiConversations.id))
      .leftJoin(aiUsageLogs, and(eq(aiUsageLogs.messageId, aiMessages.id), eq(aiUsageLogs.userId, user.id)))
      .where(eq(aiConversations.userId, user.id));
    return reply.header('Content-Disposition', 'attachment; filename="inso-account.json"').send({
      account: { ...publicUser(user), ...account }, sessions: sessionHistory, progress, attempts, hints, mistakes,
      reviews, notes: savedNotes, bookmarks: savedBookmarks, labs, exams, study, ownedCohorts,
      memberships, redemptions, ai: { conversations, messages },
    });
  });
  app.delete('/account', async (request, reply) => {
    const user = requireUser(await loadUser(request));
    if (user.role === 'SUPER_ADMIN') throw new HttpError(403, 'SUPER_ADMIN_PROTECTED');
    const body = z.object({ password: secret }).parse(request.body);
    const [account] = await db.select({ hash: schema.users.passwordHash }).from(schema.users).where(eq(schema.users.id, user.id));
    if (!account || !await verifyPassword(account.hash, body.password)) throw new HttpError(403, 'INVALID_CREDENTIALS');
    const [deleted] = await db.delete(schema.users).where(and(eq(schema.users.id, user.id), eq(schema.users.passwordHash, account.hash), eq(schema.users.role, user.role))).returning({ id: schema.users.id });
    if (!deleted) throw new HttpError(409, 'ACCOUNT_CHANGED');
    return reply.clearCookie(SESSION_COOKIE, { path: '/', secure: env.isProd, sameSite: 'lax', httpOnly: true }).code(204).send();
  });
}
