import { and, asc, count, desc, eq, inArray, sql } from 'drizzle-orm';
import type { FastifyInstance } from 'fastify';
import { createHash } from 'node:crypto';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { assertFound, HttpError } from '../lib/http.js';
import { key, parseParts, slug, storedParts, uuid } from '../lib/student-content.js';
import type { StorageAdapter } from '../lib/storage.js';
import { audit, contentActor, opsActor, pagination, params } from './admin-common.js';
import { sanitizeScreenshot, MAX_SCREENSHOT_BYTES } from './support.js';

const title = { titleAr: z.string().max(500), titleEn: z.string().max(500) };
const status = z.enum(['draft', 'review', 'published', 'archived']);
const base = { slug, topicSlug: slug, ...title, status };
const lesson = z.object({ ...base, bodyAr: z.string(), bodyEn: z.string() }).strict();
const problem = z.object({ ...base, track: z.enum(['theory', 'experimental']), year: z.number().int().min(1990).max(2100).nullable(), difficulty: z.number().int().min(1).max(5), parts: storedParts }).strict();
const syllabus = z.object({ slug, ...title, parentSlug: slug.nullable(), kind: z.enum(['unit', 'topic']), summaryAr: z.string(), summaryEn: z.string(), sortOrder: z.number().int(), prerequisiteSlugs: z.array(slug).max(100), published: z.boolean() }).strict();
const exam = z.object({ slug, ...title, durationMinutes: z.number().int().min(1).max(1440), published: z.boolean(), sections: z.array(z.object({ key, ...title, problemIds: z.array(uuid).min(1).max(100) }).strict()).min(1).max(20) }).strict();
const entities = z.enum(['lesson', 'problem']);
const { lessons, problems, syllabusNodes, examBlueprints, mediaAssets, contentRevisions, ingestionRuns, aiUsageLogs, supportTickets } = schema;
const digest = (data: Buffer | string) => createHash('sha256').update(data).digest('hex');
const search = (...values: string[]) => values.join(' ').normalize('NFKC').toLowerCase();

function editable(snapshot: Record<string, unknown>, type: z.infer<typeof entities>) {
  const pick = (names: string[]) => Object.fromEntries(names.map((name) => [name, snapshot[name]]));
  const localized = (field: string, lang: string) => {
    const value = snapshot[field];
    return typeof value === 'object' && value !== null ? (value as Record<string, unknown>)[lang] : undefined;
  };
  const common = { ...pick(['slug', 'topicSlug', 'status']), titleAr: snapshot.titleAr ?? localized('title', 'ar'), titleEn: snapshot.titleEn ?? localized('title', 'en') };
  return type === 'lesson'
    ? { ...common, bodyAr: snapshot.bodyAr ?? localized('body', 'ar'), bodyEn: snapshot.bodyEn ?? localized('body', 'en') }
    : { ...common, ...pick(['track', 'year', 'difficulty', 'parts']) };
}

export async function adminRoutes(app: FastifyInstance, { storage }: { storage: StorageAdapter }) {
  app.get('/overview', async (request) => {
    await opsActor(request);
    const [users, lessonCounts, problemCounts, tickets, runs, usage] = await Promise.all([
      db.select({ value: count() }).from(schema.users),
      db.select({ status: lessons.status, value: count() }).from(lessons).groupBy(lessons.status),
      db.select({ status: problems.status, value: count() }).from(problems).groupBy(problems.status),
      db.select({ value: count() }).from(supportTickets).where(eq(supportTickets.status, 'OPEN')),
      db.select({ id: ingestionRuns.id, packId: ingestionRuns.packId, status: ingestionRuns.status, createdAt: ingestionRuns.createdAt }).from(ingestionRuns).orderBy(desc(ingestionRuns.createdAt)).limit(5),
      db.select({ promptTokens: sql`coalesce(sum(${aiUsageLogs.promptTokens}), 0)`.mapWith(Number), completionTokens: sql`coalesce(sum(${aiUsageLogs.completionTokens}), 0)`.mapWith(Number), costUsdMilli: sql`coalesce(sum(${aiUsageLogs.costUsdMilli}), 0)`.mapWith(Number) }).from(aiUsageLogs).where(sql`${aiUsageLogs.createdAt} >= date_trunc('day', now(), 'UTC')`),
    ]);
    return { users: users[0]?.value ?? 0, lessons: lessonCounts, problems: problemCounts, openTickets: tickets[0]?.value ?? 0, runs, usage: usage[0] };
  });

  for (const [type, path, table] of [['lesson', '/lessons', lessons], ['problem', '/problems', problems]] as const) {
    app.get(path, async (r) => {
      await contentActor(r); const q = pagination.parse(r.query);
      return type === 'lesson' ? db.select().from(lessons).orderBy(desc(lessons.updatedAt), asc(lessons.id)).limit(q.limit).offset(q.offset)
        : db.select().from(problems).orderBy(desc(problems.updatedAt), asc(problems.id)).limit(q.limit).offset(q.offset);
    });
    app.get(`${path}/:id`, async (r) => {
      await contentActor(r); const { id } = params.parse(r.params);
      return assertFound(type === 'lesson' ? (await db.select().from(lessons).where(eq(lessons.id, id)))[0] : (await db.select().from(problems).where(eq(problems.id, id)))[0]);
    });
    app.post(path, async (r) => save(type, (await contentActor(r)).id, r.body));
    app.patch(`${path}/:id`, async (r) => save(type, (await contentActor(r)).id, r.body, params.parse(r.params).id, 'update'));
    app.post(`${path}/:id/publish`, async (r) => save(type, (await contentActor(r)).id, { status: 'published' }, params.parse(r.params).id, 'publish'));
    app.delete(`${path}/:id`, async (r) => {
      const actor = await contentActor(r); const { id } = params.parse(r.params);
      return db.transaction(async (tx) => {
        assertFound((await tx.delete(table).where(eq(table.id, id)).returning({ id: table.id }))[0]);
        await audit(tx, actor.id, 'delete', type, id); return { ok: true };
      });
    });
  }
  app.get('/revisions', async (r) => {
    await contentActor(r);
    const q = pagination.extend({ entityType: entities, entityId: uuid }).parse(r.query);
    return db.select().from(contentRevisions).where(and(eq(contentRevisions.entityType, q.entityType), eq(contentRevisions.entityId, q.entityId))).orderBy(desc(contentRevisions.version), desc(contentRevisions.createdAt)).limit(q.limit).offset(q.offset);
  });
  app.post('/revisions/:id/restore', async (r) => {
    const actor = await contentActor(r); const { id } = params.parse(r.params);
    const revision = assertFound((await db.select().from(contentRevisions).where(eq(contentRevisions.id, id)))[0]);
    const type = entities.parse(revision.entityType);
    return save(type, actor.id, editable(revision.snapshot, type), revision.entityId, 'restore');
  });

  app.get('/syllabus', async (r) => { await contentActor(r); return db.select().from(syllabusNodes).orderBy(asc(syllabusNodes.sortOrder), asc(syllabusNodes.slug)); });
  for (const [method, path] of [['POST', '/syllabus'], ['PATCH', '/syllabus/:id'], ['DELETE', '/syllabus/:id']] as const) app.route({ method, url: path, handler: async (r) => {
    const actor = await contentActor(r); const id = method === 'POST' ? null : params.parse(r.params).id;
    return db.transaction(async (tx) => {
      await tx.execute(sql`lock table ${syllabusNodes} in share row exclusive mode`);
      const nodes = await tx.select().from(syllabusNodes);
      const previous = id ? assertFound(nodes.find((node) => node.id === id)) : null;
      if (method === 'DELETE' && previous) {
        const referenced = nodes.some((node) => node.parentSlug === previous.slug || node.prerequisiteSlugs.includes(previous.slug)) ||
          (await tx.select({ id: lessons.id }).from(lessons).where(eq(lessons.topicSlug, previous.slug)).limit(1)).length ||
          (await tx.select({ id: problems.id }).from(problems).where(eq(problems.topicSlug, previous.slug)).limit(1)).length;
        if (referenced) throw new HttpError(409, 'SYLLABUS_REFERENCED');
        await tx.delete(syllabusNodes).where(eq(syllabusNodes.id, previous.id));
        await audit(tx, actor.id, 'delete', 'syllabus', previous.id); return { ok: true };
      }
      const input = syllabus.parse(previous ? { ...syllabus.strip().parse(previous), ...syllabus.partial().parse(r.body) } : r.body);
      if (previous && previous.slug !== input.slug) throw new HttpError(409, 'SYLLABUS_SLUG_IMMUTABLE');
      const visited = new Set([input.slug]);
      for (let parent = input.parentSlug; parent !== null;) {
        const node = nodes.find((n) => n.slug === parent);
        if (!node || visited.has(parent)) throw new HttpError(409, 'INVALID_SYLLABUS_PARENT');
        visited.add(parent); parent = node.parentSlug;
      }
      if (input.prerequisiteSlugs.some((s) => s === input.slug || !nodes.some((n) => n.slug === s))) throw new HttpError(409, 'INVALID_PREREQUISITE');
      const data = { ...input, updatedAt: new Date(), searchText: search(input.titleAr, input.titleEn, input.summaryAr, input.summaryEn), contentHash: digest(JSON.stringify(input)) };
      const [row] = id ? await tx.update(syllabusNodes).set(data).where(eq(syllabusNodes.id, id)).returning() : await tx.insert(syllabusNodes).values(data).returning();
      await audit(tx, actor.id, id ? 'update' : 'create', 'syllabus', assertFound(row).id); return row;
    });
  } });

  app.get('/exams', async (r) => { await contentActor(r); const q = pagination.parse(r.query); return db.select().from(examBlueprints).orderBy(desc(examBlueprints.updatedAt), asc(examBlueprints.id)).limit(q.limit).offset(q.offset); });
  for (const [method, path] of [['POST', '/exams'], ['PATCH', '/exams/:id'], ['DELETE', '/exams/:id']] as const) app.route({ method, url: path, handler: async (r) => {
    const actor = await contentActor(r); const id = method === 'POST' ? null : params.parse(r.params).id;
    return db.transaction(async (tx) => {
      if (method === 'DELETE' && id) {
        assertFound((await tx.delete(examBlueprints).where(eq(examBlueprints.id, id)).returning())[0]);
        await audit(tx, actor.id, 'delete', 'exam', id); return { ok: true };
      }
      const old = id ? assertFound((await tx.select().from(examBlueprints).where(eq(examBlueprints.id, id)).for('update'))[0]) : null;
      const input = exam.strip().parse(old ? { ...old, ...exam.partial().parse(r.body) } : exam.parse(r.body));
      const ids = input.sections.flatMap((s) => s.problemIds);
      if (ids.length > 100 || new Set(ids).size !== ids.length || new Set(input.sections.map((s) => s.key)).size !== input.sections.length) throw new HttpError(400, 'INVALID_EXAM_SECTIONS');
      const available = await tx.select({ id: problems.id, status: problems.status }).from(problems).where(inArray(problems.id, ids));
      if (available.length !== ids.length || (input.published && available.some((p) => p.status !== 'published'))) throw new HttpError(409, 'EXAM_PROBLEMS_UNAVAILABLE');
      const data = { ...input, updatedAt: new Date() };
      const [row] = id ? await tx.update(examBlueprints).set(data).where(eq(examBlueprints.id, id)).returning() : await tx.insert(examBlueprints).values(data).returning();
      await audit(tx, actor.id, id ? 'update' : 'create', 'exam', assertFound(row).id); return row;
    });
  } });

  app.get('/media', async (r) => { await contentActor(r); const q = pagination.parse(r.query); return db.select().from(mediaAssets).orderBy(desc(mediaAssets.createdAt), asc(mediaAssets.id)).limit(q.limit).offset(q.offset); });
  app.post('/media', async (r) => {
    const actor = await contentActor(r);
    const file = await r.file({ limits: { fileSize: MAX_SCREENSHOT_BYTES, files: 1, fields: 0, parts: 2 } });
    if (!file) throw new HttpError(400, 'MEDIA_REQUIRED');
    const bytes = await sanitizeScreenshot(await file.toBuffer(), file.mimetype);
    const sha256 = digest(bytes);
    return db.transaction(async (tx) => {
      const existing = (await tx.select().from(mediaAssets).where(eq(mediaAssets.sha256, sha256)))[0];
      if (existing) return existing;
      const [row] = await tx.insert(mediaAssets).values({ sha256, mime: file.mimetype, bytes: bytes.length, storageKey: `media/admin/${sha256}`, originalName: file.filename.slice(0, 255) }).onConflictDoNothing().returning();
      if (!row) return assertFound((await tx.select().from(mediaAssets).where(eq(mediaAssets.sha256, sha256)))[0]);
      await storage.put(row.storageKey, bytes, row.mime);
      await audit(tx, actor.id, 'create', 'media', assertFound(row).id); return row;
    });
  });
  app.delete('/media/:id', async (r) => {
    const actor = await contentActor(r); const { id } = params.parse(r.params);
    // Remove public lookup atomically; keep backing bytes for recovery and import deduplication.
    return db.transaction(async (tx) => {
      assertFound((await tx.delete(mediaAssets).where(eq(mediaAssets.id, id)).returning())[0]);
      await audit(tx, actor.id, 'delete', 'media', id); return { ok: true };
    });
  });
  app.get('/import/runs/:id', async (r) => {
    await contentActor(r); const { id } = params.parse(r.params);
    return assertFound((await db.select().from(ingestionRuns).where(eq(ingestionRuns.id, id)))[0]);
  });
}

async function save(type: z.infer<typeof entities>, actor: string, raw: unknown, id?: string, action = 'create') {
  return db.transaction(async (tx) => {
    const previous = id ? assertFound(type === 'lesson' ? (await tx.select().from(lessons).where(eq(lessons.id, id)).for('update'))[0] : (await tx.select().from(problems).where(eq(problems.id, id)).for('update'))[0]) : null;
    const input = type === 'lesson' ? lesson.parse(previous ? { ...editable(previous, type), ...lesson.partial().parse(raw) } : raw)
      : problem.parse(previous ? { ...editable(previous, type), ...problem.partial().parse(raw) } : raw);
    if (previous && previous.slug !== input.slug) throw new HttpError(409, 'CONTENT_SLUG_IMMUTABLE');
    const topic = assertFound((await tx.select().from(syllabusNodes).where(eq(syllabusNodes.slug, input.topicSlug)).for('share'))[0], 'TOPIC_NOT_FOUND');
    if (topic.kind !== 'topic' || (input.status === 'published' && !topic.published)) throw new HttpError(409, 'INVALID_CONTENT_TOPIC');
    const common = { version: (previous?.version ?? 0) + 1, updatedAt: new Date(), contentHash: digest(JSON.stringify(input)) };
    let saved: typeof lessons.$inferSelect | typeof problems.$inferSelect | undefined;
    if ('parts' in input) {
      const parts = parseParts(input.parts);
      const maxPoints = parts.reduce((sum, part) => sum + part.maxPoints, 0);
      if (!Number.isInteger(maxPoints) || maxPoints > 1_000_000) throw new HttpError(400, 'INVALID_MAX_POINTS');
      const data = { ...input, ...common, maxPoints, searchText: search(input.titleAr, input.titleEn, ...parts.flatMap((p) => [p.prompt.ar, p.prompt.en])) };
      [saved] = id ? await tx.update(problems).set(data).where(eq(problems.id, id)).returning() : await tx.insert(problems).values(data).returning();
    } else {
      const data = { ...input, ...common, publishedAt: input.status === 'published' ? new Date() : null, searchText: search(input.titleAr, input.titleEn, input.bodyAr, input.bodyEn) };
      [saved] = id ? await tx.update(lessons).set(data).where(eq(lessons.id, id)).returning() : await tx.insert(lessons).values(data).returning();
    }
    const row = assertFound(saved);
    await tx.insert(contentRevisions).values({ entityType: type, entityId: row.id, version: row.version, snapshot: editable(row, type), contentHash: row.contentHash, createdBy: actor });
    await audit(tx, actor, action, type, row.id);
    return row;
  });
}
