import { and, asc, eq, inArray } from 'drizzle-orm';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import type { AuthUser } from './auth.js';
import { assertFound, HttpError } from './http.js';
import { gradeAnswers, idInput, key, page, parseParts, partAnswers, publicPart, slug, storedParts, uuid } from './student-content.js';

const { examBlueprints: blueprints, examSessions: sessions, problems } = schema;
const navigation = z.enum(['free', 'linear']);
const sectionFields = { key, titleEn: z.string().max(200).default(''), titleAr: z.string().max(200).default('') };
// Blueprint sections either pin published problem IDs or select a bounded number
// of published problems using topic/track/difficulty filters.
const section = z.union([
  z.object({ ...sectionFields, problemIds: z.array(uuid).min(1).max(100) }),
  z.object({ ...sectionFields, count: z.number().int().min(1).max(100),
    topicSlug: slug.optional(), track: z.enum(['theory', 'experimental']).optional(),
    difficulty: z.number().int().min(1).max(5).optional() }),
]);
const sections = z.array(section).min(1).max(20).refine((items) => new Set(items.map((s) => s.key)).size === items.length);
const config = z.object({
  sections: z.array(z.object({ ...sectionFields, problems: z.array(z.object({
    id: uuid, slug, titleEn: z.string(), titleAr: z.string(), parts: storedParts,
  })).min(1) })).min(1),
  currentIndex: z.number().int().nonnegative(),
});
const examAnswers = z.record(uuid, partAnswers).refine((answers) => Object.keys(answers).length <= 100);
const saveInput = z.object({ answers: examAnswers.optional(), advance: z.boolean().optional() }).strict()
  .refine((v) => v.answers != null || v.advance === true);
const exportedSession = (row: typeof sessions.$inferSelect) => ({
  id: row.id, blueprintId: row.blueprintId, navigation: row.navigation, status: row.status,
  startedAt: row.startedAt, endsAt: row.endsAt, lastSavedAt: row.lastSavedAt, submittedAt: row.submittedAt,
  answers: row.answers, report: row.status === 'submitted' ? row.report : null,
});

// Never spread a row's config: it contains the immutable answer-key snapshot.
function presentSession(row: typeof sessions.$inferSelect) {
  const snapshot = parseConfig(row.config);
  const groups = snapshot.sections.map((s) => ({ key: s.key, titleAr: s.titleAr, titleEn: s.titleEn,
    problemIds: s.problems.map((p) => p.id) }));
  const entries = snapshot.sections.flatMap((s) => s.problems);
  const visible = row.navigation === 'linear' && row.status === 'active'
    ? entries.slice(snapshot.currentIndex, snapshot.currentIndex + 1) : entries;
  return { ...exportedSession(row), expired: row.status === 'active' && row.endsAt.getTime() <= Date.now(),
    currentIndex: snapshot.currentIndex, sections: groups,
    problems: visible.map((p) => ({ id: p.id, slug: p.slug, titleAr: p.titleAr, titleEn: p.titleEn, parts: p.parts.map(publicPart) })) };
}

function parseConfig(value: unknown) {
  const result = config.safeParse(value);
  if (!result.success) throw new HttpError(409, 'INVALID_EXAM_CONTENT');
  return result.data;
}

function gradeExam(snapshot: z.infer<typeof config>, answers: z.infer<typeof examAnswers>) {
  const entries = snapshot.sections.flatMap((s) => s.problems).map((p) => {
    // Do not award self-reported rubric points on an exam. Rubric-only work
    // remains pending; report the automatically gradable points separately.
    const graded = gradeAnswers(p.parts, answers[p.id] ?? {}).map((grade, i) => ({
      ...grade, needsReview: p.parts[i]!.rubric.some((item) => item.points > 0) || !p.parts[i]!.answer,
    }));
    return { problemId: p.id, parts: graded };
  });
  const grades = entries.flatMap((p) => p.parts);
  return { problems: entries, awarded: grades.reduce((sum, g) => sum + g.awarded, 0),
    autoGradedMax: grades.reduce((sum, g) => sum + (g.needsReview ? 0 : g.maxPoints), 0),
    maxScore: grades.reduce((sum, g) => sum + g.maxPoints, 0), needsReview: grades.some((g) => g.needsReview) };
}

export async function exportExamSessions(userId: string) {
  const rows = await db.select().from(sessions).where(eq(sessions.userId, userId));
  return rows.map(exportedSession);
}

export function registerStudentExams(app: FastifyInstance, user: (request: FastifyRequest) => AuthUser) {
  app.get('/exams/blueprints', async (request) => {
    const { limit, offset } = page.parse(request.query);
    const rows = await db.select().from(blueprints).where(eq(blueprints.published, true))
      .orderBy(asc(blueprints.slug)).limit(limit).offset(offset);
    return rows.map(({ id, slug: blueprintSlug, titleAr, titleEn, durationMinutes, sections: raw }) => {
      const parsed = sections.safeParse(raw);
      return { id, slug: blueprintSlug, titleAr, titleEn, durationMinutes,
        sections: parsed.success ? parsed.data.map((s) => ({ key: s.key, titleAr: s.titleAr, titleEn: s.titleEn,
          count: 'problemIds' in s ? s.problemIds.length : s.count })) : [] };
    });
  });

  app.post('/exams/sessions', async (request, reply) => {
    const { blueprintId, navigation: nav } = z.object({ blueprintId: uuid, navigation: navigation.default('free') }).strict().parse(request.body);
    const userId = user(request).id;
    const [blueprintRow] = await db.select().from(blueprints).where(and(eq(blueprints.id, blueprintId), eq(blueprints.published, true)));
    const blueprint = assertFound(blueprintRow);
    const parsed = sections.safeParse(blueprint.sections);
    if (!parsed.success || blueprint.durationMinutes < 1 || blueprint.durationMinutes > 1440 ||
        parsed.data.reduce((sum, s) => sum + ('problemIds' in s ? s.problemIds.length : s.count), 0) > 100) {
      throw new HttpError(409, 'INVALID_EXAM_CONTENT');
    }
    const used = new Set(parsed.data.flatMap((s) => 'problemIds' in s ? s.problemIds : []));
    const seen = new Set<string>();
    const configured = [];
    for (const s of parsed.data) {
      const pinned = 'problemIds' in s;
      const count = pinned ? s.problemIds.length : s.count;
      const rows = await db.select({ id: problems.id, slug: problems.slug, titleAr: problems.titleAr,
        titleEn: problems.titleEn, parts: problems.parts }).from(problems).where(and(eq(problems.status, 'published'),
        pinned ? inArray(problems.id, s.problemIds) : undefined,
        !pinned && s.topicSlug ? eq(problems.topicSlug, s.topicSlug) : undefined,
        !pinned && s.track ? eq(problems.track, s.track) : undefined,
        !pinned && s.difficulty ? eq(problems.difficulty, s.difficulty) : undefined,
      )).orderBy(asc(problems.slug)).limit(pinned ? count : count + used.size);
      const selected = pinned ? s.problemIds.map((id) => rows.find((row) => row.id === id))
        : rows.filter((row) => !used.has(row.id)).slice(0, count);
      if (selected.length !== count) throw new HttpError(409, 'EXAM_PROBLEMS_UNAVAILABLE');
      configured.push({ key: s.key, titleAr: s.titleAr, titleEn: s.titleEn, problems: selected.map((row) => {
        if (!row || seen.has(row.id)) throw new HttpError(409, 'EXAM_PROBLEMS_UNAVAILABLE');
        used.add(row.id);
        seen.add(row.id);
        return { ...row, parts: parseParts(row.parts) };
      }) });
    }
    const now = new Date();
    const [created] = await db.insert(sessions).values({ userId, blueprintId, navigation: nav,
      config: { sections: configured, currentIndex: 0 }, startedAt: now, lastSavedAt: now,
      endsAt: new Date(now.getTime() + blueprint.durationMinutes * 60_000) }).returning();
    return reply.code(201).send(presentSession(assertFound(created)));
  });

  app.get('/exams/sessions/:id', async (request) => {
    const { id } = idInput.parse(request.params);
    const [session] = await db.select().from(sessions).where(and(eq(sessions.id, id), eq(sessions.userId, user(request).id)));
    return presentSession(assertFound(session));
  });

  app.patch('/exams/sessions/:id', async (request) => {
    const { id } = idInput.parse(request.params);
    const patch = saveInput.parse(request.body);
    const owned = and(eq(sessions.id, id), eq(sessions.userId, user(request).id));
    return db.transaction(async (tx) => {
      const [row] = await tx.select().from(sessions).where(owned).for('update');
      const session = assertFound(row);
      const now = new Date();
      if (session.status !== 'active' || session.endsAt <= now) throw new HttpError(409, 'EXAM_CLOSED');
      const snapshot = parseConfig(session.config);
      const entries = snapshot.sections.flatMap((s) => s.problems);
      const answers = examAnswers.parse(session.answers);
      for (const [problemId, response] of Object.entries(patch.answers ?? {})) {
        const index = entries.findIndex((p) => p.id === problemId);
        if (index < 0 || (session.navigation === 'linear' && index !== snapshot.currentIndex)) {
          throw new HttpError(400, 'EXAM_PROBLEM_NOT_EDITABLE');
        }
        if (Object.keys(response).some((k) => !entries[index]!.parts.some((part) => part.key === k))) {
          throw new HttpError(400, 'UNKNOWN_PART');
        }
        answers[problemId] = { ...answers[problemId], ...response };
      }
      if (patch.advance) {
        if (session.navigation !== 'linear' || snapshot.currentIndex + 1 >= entries.length) throw new HttpError(400, 'CANNOT_ADVANCE');
        snapshot.currentIndex++;
      }
      const [saved] = await tx.update(sessions).set({ answers, config: snapshot, lastSavedAt: now }).where(owned).returning();
      return presentSession(assertFound(saved));
    });
  });

  app.post('/exams/sessions/:id/submit', async (request) => {
    const { id } = idInput.parse(request.params);
    z.object({}).strict().parse(request.body ?? {});
    const owned = and(eq(sessions.id, id), eq(sessions.userId, user(request).id));
    return db.transaction(async (tx) => {
      const [row] = await tx.select().from(sessions).where(owned).for('update');
      const session = assertFound(row);
      if (session.status === 'submitted') return presentSession(session);
      if (session.status !== 'active') throw new HttpError(409, 'EXAM_CLOSED');
      // Submissions always use saved answers; after the deadline they are frozen.
      const report = gradeExam(parseConfig(session.config), examAnswers.parse(session.answers));
      const [submitted] = await tx.update(sessions).set({ status: 'submitted', submittedAt: new Date(), report }).where(owned).returning();
      return presentSession(assertFound(submitted));
    });
  });
}
