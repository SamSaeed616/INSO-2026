import { and, asc, count, desc, eq, sql } from 'drizzle-orm';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { requireRoles, type AuthUser } from './auth.js';
import { createBilling } from './billing.js';
import { assertFound, HttpError } from './http.js';
import { randomToken } from './security.js';
import { idInput, page, uuid } from './student-content.js';

const { users, notes, bookmarks, lessons, problems, plans, coupons, couponRedemptions, cohorts,
  cohortMembers, lessonProgress, problemAttempts, examSessions } = schema;
const dayMs = 86_400_000;
const empty = z.object({}).strict();
const noteText = z.string().trim().min(1).max(20_000);
const anchor = z.string().trim().max(200);
const noteTarget = z.object({ lessonId: uuid.optional(), problemId: uuid.optional() });
const noteInput = noteTarget.extend({ body: noteText, anchor: anchor.default('') }).strict()
  .refine((v) => !(v.lessonId && v.problemId));
const bookmarkInput = z.object({ entityType: z.enum(['lesson', 'problem']), entityId: uuid }).strict();

async function checkTarget(type: 'lesson' | 'problem', id: string) {
  const table = type === 'lesson' ? lessons : problems;
  const [row] = await db.select({ id: table.id }).from(table).where(and(eq(table.id, id), eq(table.status, 'published')));
  assertFound(row);
}

export function registerStudentRecords(app: FastifyInstance, user: (request: FastifyRequest) => AuthUser) {
  app.get('/notes', async (request) => {
    const { lessonId, problemId, limit, offset } = page.merge(noteTarget).strict().parse(request.query);
    return db.select().from(notes).where(and(eq(notes.userId, user(request).id),
      lessonId ? eq(notes.lessonId, lessonId) : undefined, problemId ? eq(notes.problemId, problemId) : undefined))
      .orderBy(desc(notes.updatedAt), asc(notes.id)).limit(limit).offset(offset);
  });
  app.post('/notes', async (request, reply) => {
    const { lessonId, problemId, body, anchor: position } = noteInput.parse(request.body);
    if (lessonId) await checkTarget('lesson', lessonId);
    if (problemId) await checkTarget('problem', problemId);
    const [created] = await db.insert(notes).values({ userId: user(request).id, lessonId, problemId, body, anchor: position }).returning();
    return reply.code(201).send(assertFound(created));
  });
  app.patch('/notes/:id', async (request) => {
    const { id } = idInput.parse(request.params);
    const patch = z.object({ body: noteText.optional(), anchor: anchor.optional() }).strict()
      .refine((v) => v.body !== undefined || v.anchor !== undefined).parse(request.body);
    const [updated] = await db.update(notes).set({ ...patch, updatedAt: new Date() })
      .where(and(eq(notes.id, id), eq(notes.userId, user(request).id))).returning();
    return assertFound(updated);
  });
  app.delete('/notes/:id', async (request, reply) => {
    const { id } = idInput.parse(request.params);
    const [deleted] = await db.delete(notes).where(and(eq(notes.id, id), eq(notes.userId, user(request).id))).returning({ id: notes.id });
    assertFound(deleted);
    return reply.code(204).send();
  });

  app.get('/bookmarks', async (request) => {
    const { limit, offset, entityType } = page.extend({ entityType: bookmarkInput.shape.entityType.optional() }).parse(request.query);
    return db.select().from(bookmarks).where(and(eq(bookmarks.userId, user(request).id),
      entityType ? eq(bookmarks.entityType, entityType) : undefined))
      .orderBy(desc(bookmarks.createdAt), asc(bookmarks.id)).limit(limit).offset(offset);
  });
  app.post('/bookmarks', async (request, reply) => {
    const body = bookmarkInput.parse(request.body);
    await checkTarget(body.entityType, body.entityId);
    const userId = user(request).id;
    const [created] = await db.insert(bookmarks).values({ userId, ...body }).onConflictDoNothing({
      target: [bookmarks.userId, bookmarks.entityType, bookmarks.entityId],
    }).returning();
    if (created) return reply.code(201).send(created);
    const [existing] = await db.select().from(bookmarks).where(and(eq(bookmarks.userId, userId),
      eq(bookmarks.entityType, body.entityType), eq(bookmarks.entityId, body.entityId)));
    return assertFound(existing);
  });
  app.delete('/bookmarks/:id', async (request, reply) => {
    const { id } = idInput.parse(request.params);
    const [deleted] = await db.delete(bookmarks).where(and(eq(bookmarks.id, id), eq(bookmarks.userId, user(request).id)))
      .returning({ id: bookmarks.id });
    assertFound(deleted);
    return reply.code(204).send();
  });

  app.get('/billing/status', async (request) => {
    empty.parse(request.query);
    const account = user(request);
    const active = Boolean(account.planId && (!account.planExpiresAt || Date.parse(account.planExpiresAt) > Date.now()));
    const [plan] = await db.select({ id: plans.id, slug: plans.slug, nameAr: plans.nameAr, nameEn: plans.nameEn,
      features: plans.features, quotas: plans.quotas }).from(plans).where(active ? eq(plans.id, account.planId!) : eq(plans.slug, 'free'));
    return { ...createBilling(), plan: plan ?? null, planExpiresAt: active ? account.planExpiresAt : null };
  });
  app.post('/billing/redeem', async (request) => {
    const { code } = z.object({ code: z.string().trim().min(1).max(100) }).strict().parse(request.body);
    const userId = user(request).id;
    return db.transaction(async (tx) => {
      const [account] = await tx.select({ planId: users.planId, expiresAt: users.planExpiresAt })
        .from(users).where(eq(users.id, userId)).for('update');
      const owner = assertFound(account);
      const [coupon] = await tx.select().from(coupons).where(eq(coupons.code, code)).for('update');
      const now = new Date();
      if (!coupon || coupon.revokedAt || (coupon.expiresAt && coupon.expiresAt <= now) ||
          coupon.uses >= coupon.maxUses || coupon.durationDays < 1 || coupon.durationDays > 36_500) {
        throw new HttpError(400, 'COUPON_UNAVAILABLE');
      }
      if (owner.planId && !owner.expiresAt) throw new HttpError(409, 'NON_EXPIRING_PLAN');
      const [redeemed] = await tx.insert(couponRedemptions).values({ userId, couponId: coupon.id })
        .onConflictDoNothing({ target: [couponRedemptions.couponId, couponRedemptions.userId] })
        .returning({ id: couponRedemptions.id });
      if (!redeemed) throw new HttpError(409, 'COUPON_ALREADY_REDEEMED');
      const base = owner.planId === coupon.planId ? Math.max(owner.expiresAt?.getTime() ?? 0, now.getTime()) : now.getTime();
      const planExpiresAt = new Date(base + coupon.durationDays * dayMs);
      await tx.update(coupons).set({ uses: coupon.uses + 1 }).where(eq(coupons.id, coupon.id));
      await tx.update(users).set({ planId: coupon.planId, planExpiresAt, updatedAt: now }).where(eq(users.id, userId));
      return { planId: coupon.planId, planExpiresAt };
    });
  });

  app.post('/cohorts', async (request, reply) => {
    const coach = requireRoles(user(request), ['COACH']);
    const { name } = z.object({ name: z.string().trim().min(1).max(150) }).strict().parse(request.body);
    const [created] = await db.insert(cohorts).values({ ownerId: coach.id, name, inviteCode: randomToken(18) }).returning();
    return reply.code(201).send(assertFound(created));
  });
  app.post('/cohorts/join', async (request) => {
    const { inviteCode, shareProgress } = z.object({ inviteCode: z.string().trim().min(1).max(100),
      shareProgress: z.boolean().optional() }).strict().parse(request.body);
    const [cohort] = await db.select({ id: cohorts.id, name: cohorts.name }).from(cohorts).where(eq(cohorts.inviteCode, inviteCode));
    const found = assertFound(cohort);
    const [membership] = await db.insert(cohortMembers).values({ cohortId: found.id, userId: user(request).id,
      shareProgress: shareProgress ?? false })
      .onConflictDoUpdate({ target: [cohortMembers.cohortId, cohortMembers.userId],
        set: { shareProgress: shareProgress ?? sql`${cohortMembers.shareProgress}` } })
      .returning({ shareProgress: cohortMembers.shareProgress });
    return { ...found, ...membership };
  });
  app.get('/cohorts/:id/summary', async (request) => {
    const coach = requireRoles(user(request), ['COACH']);
    const { id } = idInput.parse(request.params);
    const [cohort] = await db.select({ id: cohorts.id, name: cohorts.name }).from(cohorts)
      .where(and(eq(cohorts.id, id), eq(cohorts.ownerId, coach.id)));
    const found = assertFound(cohort);
    const { limit, offset } = page.parse(request.query);
    // Aggregate only explicitly shared progress; no answers, notes, or AI data.
    const members = await db.select({ userId: users.id, name: users.name,
      lessonsCompleted: sql<number>`(select count(*)::int from ${lessonProgress} where ${lessonProgress.userId} = ${users.id} and ${lessonProgress.completed})`,
      attempts: sql<number>`(select count(*)::int from ${problemAttempts} where ${problemAttempts.userId} = ${users.id})`,
      examsSubmitted: sql<number>`(select count(*)::int from ${examSessions} where ${examSessions.userId} = ${users.id} and ${examSessions.status} = ${'submitted'})`,
    }).from(cohortMembers).innerJoin(users, eq(cohortMembers.userId, users.id)).innerJoin(cohorts, eq(cohortMembers.cohortId, cohorts.id))
      .where(and(eq(cohortMembers.cohortId, id), eq(cohorts.ownerId, coach.id), eq(cohortMembers.shareProgress, true)))
      .orderBy(asc(users.name), asc(users.id)).limit(limit).offset(offset);
    const [total] = await db.select({ count: count() }).from(cohortMembers)
      .innerJoin(cohorts, eq(cohortMembers.cohortId, cohorts.id))
      .where(and(eq(cohortMembers.cohortId, id), eq(cohorts.ownerId, coach.id), eq(cohortMembers.shareProgress, true)));
    return { ...found, total: total?.count ?? 0, members };
  });
}
