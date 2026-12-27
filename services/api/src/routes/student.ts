import { and, asc, count, desc, eq, gte, ilike, lte, sql, sum } from 'drizzle-orm';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { loadUser, requireRoles, type AuthUser } from '../lib/auth.js';
import { assertFound, HttpError } from '../lib/http.js';
import { ROLES } from '../lib/rbac.js';
import { ilikePattern } from '../lib/search.js';
import { gradeAnswers, idInput, key, page, parseParts, partAnswers, publicPart, slug } from '../lib/student-content.js';
import { registerStudentExams } from '../lib/student-exams.js';
import { registerStudentRecords } from '../lib/student-records.js';

const { lessons, lessonProgress, problems, problemAttempts, mistakeVault, spacedRepetitionItems: reviews,
  labSessions, examSessions, studyEvents, users } = schema;
const dayMs = 86_400_000;
const slugInput = z.object({ slug }).strict();
const contentQuery = page.extend({ q: z.string().trim().min(1).max(150).optional(), topic: slug.optional() });
const problemQuery = contentQuery.extend({ track: z.enum(['theory', 'experimental']).optional(),
  year: z.coerce.number().int().min(1990).max(2100).optional(), difficulty: z.coerce.number().int().min(1).max(5).optional() });
const attemptInput = z.object({ answers: partAnswers.default({}), hintsUsed: z.number().int().min(0).max(1000).default(0),
  selfScore: z.number().min(0).max(1_000_000),
  errorTags: z.array(z.string().trim().min(1).max(64)).max(20).default([]),
  rubricAwards: z.record(key, z.number().min(0).max(1_000_000)).refine((awards) => Object.keys(awards).length <= 100).default({}),
}).strict();
const lessonSummary = { id: lessons.id, slug: lessons.slug, topicSlug: lessons.topicSlug, titleAr: lessons.titleAr,
  titleEn: lessons.titleEn, version: lessons.version, publishedAt: lessons.publishedAt };
// The ingestion index includes private parts. Match only the public metadata.
const problemSearch = sql<string>`regexp_replace(translate(lower(concat_ws(' ', ${problems.titleAr}, ${problems.titleEn},
  ${problems.slug}, ${problems.topicSlug})), ${'أإآةى٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹'}, ${'اااهي01234567890123456789'}),
  ${'[\u064B-\u065F\u0670]'}, '', 'g')`;
const problemSummary = { id: problems.id, slug: problems.slug, topicSlug: problems.topicSlug, titleAr: problems.titleAr,
  titleEn: problems.titleEn, track: problems.track, year: problems.year, difficulty: problems.difficulty,
  maxPoints: problems.maxPoints, version: problems.version };

export async function studentRoutes(app: FastifyInstance) {
  const authenticated = new WeakMap<FastifyRequest, AuthUser>();
  app.addHook('onRequest', async (request, reply) => {
    reply.header('Cache-Control', 'no-store');
    authenticated.set(request, requireRoles(await loadUser(request), ROLES));
  });
  const user = (request: FastifyRequest) => authenticated.get(request)!;
  // Paid content gate: full bodies need an active plan or an admin role.
  // Free trial sees only `sample-` slugs; there is no download endpoint.
  const entitled = (request: FastifyRequest, slugName: string) => {
    const u = user(request);
    if (slugName.startsWith('sample-')) return true;
    if (u.role !== 'STUDENT') return true;
    return Boolean(u.planId && (!u.planExpiresAt || new Date(u.planExpiresAt) > new Date()));
  };

  app.get('/lessons', async (request) => {
    const { q, topic, limit, offset } = contentQuery.parse(request.query);
    return db.select({ ...lessonSummary, progress: lessonProgress.progress, completed: lessonProgress.completed }).from(lessons)
      .leftJoin(lessonProgress, and(eq(lessonProgress.lessonId, lessons.id), eq(lessonProgress.userId, user(request).id)))
      .where(and(eq(lessons.status, 'published'), topic ? eq(lessons.topicSlug, topic) : undefined,
        q ? ilike(lessons.searchText, ilikePattern(q)) : undefined))
      .orderBy(asc(lessons.slug)).limit(limit).offset(offset);
  });
  app.get('/lessons/:slug', async (request) => {
    const { slug: name } = slugInput.parse(request.params);
    const [lesson] = await db.select({ ...lessonSummary, bodyAr: lessons.bodyAr, bodyEn: lessons.bodyEn,
      progress: lessonProgress.progress, completed: lessonProgress.completed }).from(lessons)
      .leftJoin(lessonProgress, and(eq(lessonProgress.lessonId, lessons.id), eq(lessonProgress.userId, user(request).id)))
      .where(and(eq(lessons.status, 'published'), eq(lessons.slug, name)));
    const found = assertFound(lesson);
    if (!entitled(request, name)) {
      throw new HttpError(403, 'PLAN_REQUIRED', 'This lesson is part of the subscription.');
    }
    return found;
  });
  app.post('/lessons/:id/progress', async (request) => {
    const { id: lessonId } = idInput.parse(request.params);
    const { progress } = z.object({ progress: z.number().int().min(0).max(100) }).strict().parse(request.body);
    const userId = user(request).id;
    const [lesson] = await db.select({ id: lessons.id }).from(lessons).where(and(eq(lessons.id, lessonId), eq(lessons.status, 'published')));
    assertFound(lesson);
    const values = { progress, completed: progress === 100, updatedAt: new Date() };
    const [updated] = await db.insert(lessonProgress).values({ userId, lessonId, ...values })
      .onConflictDoUpdate({ target: [lessonProgress.userId, lessonProgress.lessonId], set: values }).returning();
    return assertFound(updated);
  });

  app.get('/problems', async (request) => {
    const { q, topic, track, year, difficulty, limit, offset } = problemQuery.parse(request.query);
    return db.select(problemSummary).from(problems).where(and(eq(problems.status, 'published'),
      q ? ilike(problemSearch, ilikePattern(q)) : undefined, topic ? eq(problems.topicSlug, topic) : undefined,
      track ? eq(problems.track, track) : undefined, year == null ? undefined : eq(problems.year, year),
      difficulty == null ? undefined : eq(problems.difficulty, difficulty)))
      .orderBy(asc(problems.slug)).limit(limit).offset(offset);
  });
  app.get('/problems/:slug', async (request) => {
    const { slug: name } = slugInput.parse(request.params);
    const [problem] = await db.select({ ...problemSummary, parts: problems.parts }).from(problems)
      .where(and(eq(problems.slug, name), eq(problems.status, 'published')));
    if (!entitled(request, name)) {
      throw new HttpError(403, 'PLAN_REQUIRED', 'This problem is part of the subscription.');
    }
    const { parts, ...metadata } = assertFound(problem);
    return { ...metadata, parts: parseParts(parts).map((part) => ({ ...publicPart(part), hints: part.hints })) };
  });
  app.post('/problems/:id/attempts', async (request, reply) => {
    const { id: problemId } = idInput.parse(request.params);
    const { answers, hintsUsed, selfScore, rubricAwards, errorTags } = attemptInput.parse(request.body);
    const userId = user(request).id;
    const [problem] = await db.select({ parts: problems.parts }).from(problems)
      .where(and(eq(problems.id, problemId), eq(problems.status, 'published')));
    const parts = parseParts(assertFound(problem).parts);
    const maxScore = parts.reduce((sum, part) => sum + part.maxPoints, 0);
    if (selfScore > maxScore) throw new HttpError(400, 'SELF_SCORE_EXCEEDS_MAX');
    const partResults = gradeAnswers(parts, answers, rubricAwards);
    const tags = [...new Set(errorTags)];
    const result = await db.transaction(async (tx) => {
      // The vault has no unique constraint. Serialize writes via the owner row
      // so concurrent submissions cannot insert two vault entries for a problem.
      const [owner] = await tx.select({ id: users.id }).from(users).where(eq(users.id, userId)).for('update');
      assertFound(owner);
      const [row] = await tx.insert(problemAttempts).values({ userId, problemId, hintsUsed, errorTags: tags,
        selfScore: Math.round(selfScore), maxScore: Math.round(maxScore), partResults,
        answerPayload: { answers, rubricAwards, selfScore, maxScore } }).returning();
      const attempt = assertFound(row);
      if (selfScore < maxScore || hintsUsed >= 2) {
        const now = new Date();
        const update = { attemptId: attempt.id, errorTags: tags, resolved: false, updatedAt: now };
        const updated = await tx.update(mistakeVault).set(update)
          .where(and(eq(mistakeVault.userId, userId), eq(mistakeVault.problemId, problemId))).returning({ id: mistakeVault.id });
        if (updated.length === 0) await tx.insert(mistakeVault).values({ userId, problemId, ...update });
        await tx.insert(reviews).values({ userId, problemId, nextReviewAt: now, updatedAt: now })
          .onConflictDoUpdate({ target: [reviews.userId, reviews.problemId], set: { nextReviewAt: now, updatedAt: now } });
      }
      return attempt;
    });
    return reply.code(201).send({ ...result, selfScore, maxScore,
      revealed: parts.map(({ key: partKey, answer, rubric, solution }) => ({ key: partKey, answer, rubric, solution })) });
  });

  app.get('/mistakes', async (request) => {
    const { limit, offset } = page.parse(request.query);
    return db.select({ mistake: mistakeVault, problem: problemSummary }).from(mistakeVault)
      .innerJoin(problems, eq(mistakeVault.problemId, problems.id))
      .where(and(eq(mistakeVault.userId, user(request).id), eq(problems.status, 'published')))
      .orderBy(desc(mistakeVault.updatedAt), asc(mistakeVault.id)).limit(limit).offset(offset);
  });
  app.patch('/mistakes/:id', async (request) => {
    const { id } = idInput.parse(request.params);
    const patch = z.object({ note: z.string().trim().max(8000).optional(), resolved: z.boolean().optional() }).strict()
      .refine((v) => v.note !== undefined || v.resolved !== undefined).parse(request.body);
    const [updated] = await db.update(mistakeVault).set({ ...patch, updatedAt: new Date() })
      .where(and(eq(mistakeVault.userId, user(request).id), eq(mistakeVault.id, id))).returning();
    return assertFound(updated);
  });
  app.get('/review/due', async (request) => {
    const { limit, offset } = page.parse(request.query);
    return db.select({ review: reviews, problem: problemSummary }).from(reviews)
      .innerJoin(problems, eq(reviews.problemId, problems.id))
      .where(and(eq(reviews.userId, user(request).id), lte(reviews.nextReviewAt, new Date()), eq(problems.status, 'published')))
      .orderBy(asc(reviews.nextReviewAt), asc(reviews.id)).limit(limit).offset(offset);
  });
  app.post('/review/:id/rate', async (request) => {
    const { id } = idInput.parse(request.params);
    const { quality } = z.object({ quality: z.number().int().min(0).max(5) }).strict().parse(request.body);
    const owned = and(eq(reviews.userId, user(request).id), eq(reviews.id, id));
    return db.transaction(async (tx) => {
      const [row] = await tx.select().from(reviews).where(owned).for('update');
      const current = assertFound(row);
      const now = new Date();
      if (current.nextReviewAt > now) throw new HttpError(409, 'REVIEW_NOT_DUE');
      const miss = 5 - quality;
      const easeFactor = Math.max(1300, current.easeFactor + 100 - miss * (80 + miss * 20));
      const passed = quality >= 3;
      const intervalDays = !passed || current.repetitions === 0 ? 1 : current.repetitions === 1 ? 6 :
        Math.min(36_500, Math.max(1, Math.round(current.intervalDays * current.easeFactor / 1000)));
      const [updated] = await tx.update(reviews).set({ easeFactor, intervalDays, repetitions: passed ? current.repetitions + 1 : 0,
        lastQuality: quality, lapses: current.lapses + (passed ? 0 : 1), updatedAt: now,
        nextReviewAt: new Date(now.getTime() + intervalDays * dayMs) }).where(owned).returning();
      return assertFound(updated);
    });
  });

  app.get('/labs/sessions', async (request) => {
    const { labKey, limit, offset } = page.extend({ labKey: slug.optional() }).parse(request.query);
    return db.select().from(labSessions).where(and(eq(labSessions.userId, user(request).id), labKey ? eq(labSessions.labKey, labKey) : undefined))
      .orderBy(desc(labSessions.updatedAt), asc(labSessions.id)).limit(limit).offset(offset);
  });
  app.post('/labs/sessions', async (request, reply) => {
    const body = z.object({ labKey: slug, title: z.string().trim().max(200).default(''),
      payload: z.record(z.string(), z.unknown()).default({}) }).strict().parse(request.body);
    const [created] = await db.insert(labSessions).values({ userId: user(request).id, ...body }).returning();
    return reply.code(201).send(assertFound(created));
  });
  app.delete('/labs/sessions', async (request, reply) => {
    const { id } = idInput.parse(request.query);
    const [deleted] = await db.delete(labSessions).where(and(eq(labSessions.userId, user(request).id), eq(labSessions.id, id)))
      .returning({ id: labSessions.id });
    assertFound(deleted);
    return reply.code(204).send();
  });

  app.get('/analytics/summary', async (request) => {
    z.object({}).strict().parse(request.query);
    const userId = user(request).id;
    const [progress] = await db.select({ completedLessons: count() }).from(lessonProgress)
      .where(and(eq(lessonProgress.userId, userId), eq(lessonProgress.completed, true)));
    const [attempts] = await db.select({ attempts: count(), selfScore: sum(problemAttempts.selfScore), maxScore: sum(problemAttempts.maxScore) })
      .from(problemAttempts).where(eq(problemAttempts.userId, userId));
    const [mistakes] = await db.select({ unresolvedMistakes: count() }).from(mistakeVault)
      .where(and(eq(mistakeVault.userId, userId), eq(mistakeVault.resolved, false)));
    const [due] = await db.select({ dueReviews: count() }).from(reviews)
      .where(and(eq(reviews.userId, userId), lte(reviews.nextReviewAt, new Date())));
    const [exams] = await db.select({ submittedExams: count() }).from(examSessions)
      .where(and(eq(examSessions.userId, userId), eq(examSessions.status, 'submitted')));
    const [labs] = await db.select({ savedLabs: count() }).from(labSessions).where(eq(labSessions.userId, userId));
    const [events] = await db.select({ studyMinutes: sum(studyEvents.minutes) }).from(studyEvents).where(eq(studyEvents.userId, userId));
    return { ...progress, ...mistakes, ...due, ...exams, ...labs, attempts: attempts?.attempts ?? 0,
      selfScore: Number(attempts?.selfScore ?? 0), maxScore: Number(attempts?.maxScore ?? 0), studyMinutes: Number(events?.studyMinutes ?? 0) };
  });
  app.get('/analytics/export', async (request, reply) => {
    const { since } = z.object({ since: z.string().datetime({ offset: true }).optional() }).strict().parse(request.query);
    const start = since ? new Date(since) : undefined;
    const userId = user(request).id;
    const progress = await db.select({ lessonId: lessonProgress.lessonId, progress: lessonProgress.progress,
      completed: lessonProgress.completed, updatedAt: lessonProgress.updatedAt }).from(lessonProgress)
      .where(and(eq(lessonProgress.userId, userId), start ? gte(lessonProgress.updatedAt, start) : undefined));
    const attempts = await db.select({ problemId: problemAttempts.problemId, hintsUsed: problemAttempts.hintsUsed,
      selfScore: problemAttempts.selfScore, maxScore: problemAttempts.maxScore, createdAt: problemAttempts.createdAt }).from(problemAttempts)
      .where(and(eq(problemAttempts.userId, userId), start ? gte(problemAttempts.createdAt, start) : undefined));
    const exams = await db.select({ blueprintId: examSessions.blueprintId, submittedAt: examSessions.submittedAt, report: examSessions.report })
      .from(examSessions).where(and(eq(examSessions.userId, userId), eq(examSessions.status, 'submitted'),
        start ? gte(examSessions.submittedAt, start) : undefined));
    const events = await db.select({ kind: studyEvents.kind, minutes: studyEvents.minutes, createdAt: studyEvents.createdAt }).from(studyEvents)
      .where(and(eq(studyEvents.userId, userId), start ? gte(studyEvents.createdAt, start) : undefined));
    return reply.header('Content-Disposition', 'attachment; filename="inso-analytics.json"').send({ progress, attempts, exams, events });
  });
  registerStudentExams(app, user);
  registerStudentRecords(app, user);
}
