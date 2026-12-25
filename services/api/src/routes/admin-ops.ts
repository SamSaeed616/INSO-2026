import { and, asc, count, desc, eq, ilike, isNull, or, sql } from 'drizzle-orm';
import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { env } from '../env.js';
import { assertFound, HttpError } from '../lib/http.js';
import { outranks, ROLES } from '../lib/rbac.js';
import { slug, uuid } from '../lib/student-content.js';
import { audit, opsActor, pagination, params, superActor } from './admin-common.js';

const { aiSettings, siteSettings, aiUsageLogs, auditLogs, users, sessions, supportTickets, ticketMessages, plans, coupons, changelogEntries, cohorts } = schema;
const role = z.enum(ROLES);
const ticketStatus = z.enum(['OPEN', 'PENDING', 'RESOLVED', 'CLOSED']);
const priority = z.enum(['low', 'normal', 'high', 'urgent']);
const label = z.string().max(500);
const int = z.number().int().min(0).max(1_000_000_000);
const date = z.string().datetime({ offset: true }).transform((s) => new Date(s));
const plan = z.object({ slug, nameAr: label, nameEn: label, descriptionAr: label, descriptionEn: label, priceMonthlyCents: int, priceAnnualCents: int, currency: z.string().regex(/^[A-Z]{3}$/), visible: z.boolean(), features: z.array(z.object({ ar: label, en: label })).max(100), quotas: z.record(z.union([int, z.boolean()])), sortOrder: int }).strict();
const coupon = z.object({ code: z.string().trim().min(1).max(100), planId: uuid, durationDays: z.number().int().min(1).max(36500), maxUses: int.min(1), expiresAt: date.nullable(), revokedAt: date.nullable() }).strict();
const changelog = z.object({ slug, kind: z.enum(['feature', 'content', 'lab', 'fix']), titleAr: label, titleEn: label, bodyAr: z.string(), bodyEn: z.string(), publishedAt: date }).strict();
const site = z.object({ maintenanceMode: z.boolean(), registrationOpen: z.boolean(), defaultLocale: z.enum(['en', 'ar']), announcementAr: label, announcementEn: label, announcementEnabled: z.boolean() }).strict();
const ai = z.object({ systemPrompt: z.string().max(12000), temperatureMilli: int.max(2000), maxTokens: int.min(1).max(8192), visionEnabled: z.boolean(), marketingHelper: z.boolean(), quotas: z.record(int) }).strict();
const publicAccount = { id: users.id, email: users.email, name: users.name, role: users.role, suspendedAt: users.suspendedAt, createdAt: users.createdAt };
const aiConfig = () => {
  const secret = env.AI_API_KEY.trim();
  return { provider: env.AI_PROVIDER, model: env.AI_MODEL, visionModel: env.AI_VISION_MODEL, hasApiKey: !!secret, maskedKey: secret ? `••••${secret.length > 4 ? secret.slice(-4) : ''}` : null };
};

export async function adminOpsRoutes(app: FastifyInstance) {
  app.get('/tickets', async (r) => {
    await opsActor(r); const q = pagination.extend({ status: ticketStatus.optional(), priority: priority.optional() }).parse(r.query);
    return db.select().from(supportTickets).where(and(q.status ? eq(supportTickets.status, q.status) : undefined, q.priority ? eq(supportTickets.priority, q.priority) : undefined)).orderBy(desc(supportTickets.updatedAt), asc(supportTickets.id)).limit(q.limit).offset(q.offset);
  });
  app.get('/tickets/:id', async (r) => {
    await opsActor(r); const { id } = params.parse(r.params);
    const ticket = assertFound((await db.select().from(supportTickets).where(eq(supportTickets.id, id)))[0]);
    const q = pagination.parse(r.query);
    const messages = await db.select().from(ticketMessages).where(eq(ticketMessages.ticketId, id)).orderBy(desc(ticketMessages.createdAt), asc(ticketMessages.id)).limit(q.limit).offset(q.offset);
    return { ...ticket, messages };
  });
  app.post('/tickets/:id/reply', async (r) => {
    const actor = await opsActor(r); const { id } = params.parse(r.params);
    const body = z.object({ body: z.string().trim().min(1).max(5000), internal: z.boolean().default(false) }).strict().parse(r.body);
    return db.transaction(async (tx) => {
      assertFound((await tx.update(supportTickets).set({ updatedAt: new Date() }).where(eq(supportTickets.id, id)).returning({ id: supportTickets.id }))[0]);
      const [message] = await tx.insert(ticketMessages).values({ ...body, ticketId: id, authorId: actor.id }).returning();
      await audit(tx, actor.id, 'reply', 'ticket', id); return message;
    });
  });
  app.patch('/tickets/:id', async (r) => {
    const actor = await opsActor(r); const { id } = params.parse(r.params);
    const data = z.object({ status: ticketStatus.optional(), priority: priority.optional() }).strict().parse(r.body);
    return db.transaction(async (tx) => {
      const row = assertFound((await tx.update(supportTickets).set({ ...data, updatedAt: new Date() }).where(eq(supportTickets.id, id)).returning())[0]);
      await audit(tx, actor.id, 'update', 'ticket', id); return row;
    });
  });
  app.get('/users', async (r) => {
    await opsActor(r); const q = pagination.extend({ search: z.string().trim().max(100).optional(), role: role.optional() }).parse(r.query);
    const pattern = q.search && `%${q.search.replace(/[\\%_]/g, '\\$&')}%`;
    return db.select(publicAccount).from(users).where(and(q.role ? eq(users.role, q.role) : undefined, pattern ? or(ilike(users.name, pattern), ilike(users.email, pattern)) : undefined)).orderBy(desc(users.createdAt), asc(users.id)).limit(q.limit).offset(q.offset);
  });
  app.patch('/users/:id', async (r) => {
    const actor = await opsActor(r); const { id } = params.parse(r.params);
    const data = z.object({ role: role.optional(), suspended: z.boolean().optional(), revokeSessions: z.literal(true).optional() }).strict().refine((v) => Object.keys(v).length > 0).parse(r.body);
    if (id === actor.id || (data.role && actor.role !== 'SUPER_ADMIN')) throw new HttpError(403, 'FORBIDDEN');
    return db.transaction(async (tx) => {
      const account = assertFound((await tx.select(publicAccount).from(users).where(eq(users.id, id)).for('update'))[0]);
      if (!outranks(actor.role, account.role)) throw new HttpError(403, 'FORBIDDEN');
      const now = new Date();
      const [row] = await tx.update(users).set({ role: data.role, suspendedAt: data.suspended == null ? undefined : data.suspended ? now : null, updatedAt: now }).where(eq(users.id, id)).returning(publicAccount);
      if (data.revokeSessions || data.suspended || (data.role && data.role !== account.role)) await tx.update(sessions).set({ revokedAt: now }).where(and(eq(sessions.userId, id), isNull(sessions.revokedAt)));
      await audit(tx, actor.id, data.role ? 'change_role' : data.suspended != null ? data.suspended ? 'suspend' : 'unsuspend' : 'revoke_sessions', 'user', id); return row;
    });
  });
  app.get('/cohorts', async (r) => {
    await opsActor(r); const q = pagination.parse(r.query);
    return db.select({ id: cohorts.id, name: cohorts.name, ownerId: cohorts.ownerId, createdAt: cohorts.createdAt }).from(cohorts).orderBy(desc(cohorts.createdAt), asc(cohorts.id)).limit(q.limit).offset(q.offset);
  });
  app.get('/plans', async (r) => { await opsActor(r); const q = pagination.parse(r.query); return db.select().from(plans).orderBy(asc(plans.sortOrder), asc(plans.id)).limit(q.limit).offset(q.offset); });
  app.get('/coupons', async (r) => { await opsActor(r); const q = pagination.parse(r.query); return db.select().from(coupons).orderBy(desc(coupons.createdAt), asc(coupons.id)).limit(q.limit).offset(q.offset); });
  app.get('/changelog', async (r) => { await opsActor(r); const q = pagination.parse(r.query); return db.select().from(changelogEntries).orderBy(desc(changelogEntries.publishedAt), asc(changelogEntries.id)).limit(q.limit).offset(q.offset); });
  for (const [method, suffix] of [['POST', ''], ['PATCH', '/:id']] as const) {
    app.route({ method, url: `/plans${suffix}`, handler: async (r) => {
      const actor = await opsActor(r);
      return db.transaction(async (tx) => {
        const row = assertFound(method === 'POST' ? (await tx.insert(plans).values(plan.parse(r.body)).returning())[0]
          : (await tx.update(plans).set({ ...plan.partial().parse(r.body), updatedAt: new Date() }).where(eq(plans.id, params.parse(r.params).id)).returning())[0]);
        await audit(tx, actor.id, method === 'POST' ? 'create' : 'update', 'plan', row.id); return row;
      });
    } });
    app.route({ method, url: `/coupons${suffix}`, handler: async (r) => {
      const actor = await opsActor(r);
      return db.transaction(async (tx) => {
        let row;
        if (method === 'POST') [row] = await tx.insert(coupons).values(coupon.parse(r.body)).returning();
        else {
          const { id } = params.parse(r.params); const data = coupon.partial().parse(r.body);
          const old = assertFound((await tx.select().from(coupons).where(eq(coupons.id, id)).for('update'))[0]);
          if (data.maxUses != null && data.maxUses < old.uses) throw new HttpError(409, 'COUPON_ALREADY_USED');
          [row] = await tx.update(coupons).set(data).where(eq(coupons.id, id)).returning();
        }
        await audit(tx, actor.id, method === 'POST' ? 'create' : 'update', 'coupon', assertFound(row).id); return row;
      });
    } });
    app.route({ method, url: `/changelog${suffix}`, handler: async (r) => {
      const actor = await opsActor(r);
      return db.transaction(async (tx) => {
        const row = assertFound(method === 'POST' ? (await tx.insert(changelogEntries).values(changelog.parse(r.body)).returning())[0]
          : (await tx.update(changelogEntries).set(changelog.partial().parse(r.body)).where(eq(changelogEntries.id, params.parse(r.params).id)).returning())[0]);
        await audit(tx, actor.id, method === 'POST' ? 'create' : 'update', 'changelog', row.id); return row;
      });
    } });
  }
  app.delete('/changelog/:id', async (r) => {
    const actor = await opsActor(r); const { id } = params.parse(r.params);
    return db.transaction(async (tx) => {
      assertFound((await tx.delete(changelogEntries).where(eq(changelogEntries.id, id)).returning())[0]);
      await audit(tx, actor.id, 'delete', 'changelog', id); return { ok: true };
    });
  });
  app.get('/ai/settings', async (r) => { await superActor(r); return { ...(await db.select().from(aiSettings).where(eq(aiSettings.id, 'global')))[0], ...aiConfig() }; });
  app.patch('/ai/settings', async (r) => {
    const actor = await superActor(r); const data = ai.partial().parse(r.body);
    return db.transaction(async (tx) => {
      const [row] = await tx.insert(aiSettings).values({ id: 'global', ...data }).onConflictDoUpdate({ target: aiSettings.id, set: { ...data, updatedAt: new Date() } }).returning();
      await audit(tx, actor.id, 'update', 'ai_settings', 'global'); return { ...row, ...aiConfig() };
    });
  });
  app.get('/site/settings', async (r) => { await superActor(r); return (await db.select().from(siteSettings).where(eq(siteSettings.id, 'global')))[0] ?? { maintenanceMode: false, registrationOpen: true, defaultLocale: 'en', announcementAr: '', announcementEn: '', announcementEnabled: false }; });
  app.patch('/site/settings', async (r) => {
    const actor = await superActor(r); const data = site.partial().parse(r.body);
    return db.transaction(async (tx) => {
      const [row] = await tx.insert(siteSettings).values({ id: 'global', ...data }).onConflictDoUpdate({ target: siteSettings.id, set: { ...data, updatedAt: new Date() } }).returning();
      await audit(tx, actor.id, 'update', 'site_settings', 'global'); return row;
    });
  });
  app.get('/ai/usage', async (r) => {
    await opsActor(r); const q = pagination.parse(r.query);
    const t = aiUsageLogs;
    return db.select({ provider: t.provider, model: t.model, requests: count(), promptTokens: sql`sum(${t.promptTokens})`.mapWith(Number), completionTokens: sql`sum(${t.completionTokens})`.mapWith(Number), costUsdMilli: sql`sum(${t.costUsdMilli})`.mapWith(Number) }).from(t).groupBy(t.provider, t.model).orderBy(asc(t.provider), asc(t.model)).limit(q.limit).offset(q.offset);
  });
  app.get('/audit', async (r) => {
    await opsActor(r); const q = pagination.parse(r.query);
    return db.select().from(auditLogs).orderBy(desc(auditLogs.createdAt), asc(auditLogs.id)).limit(q.limit).offset(q.offset);
  });
}
