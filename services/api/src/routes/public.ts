import { and, asc, desc, eq, inArray, lte, count, sql } from 'drizzle-orm';
import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { googleEnabled } from './google.js';

const changelogTags = ['feature', 'content', 'lab', 'fix'] as const;
const defaultConfig = {
  maintenanceMode: false,
  registrationOpen: true,
  defaultLocale: 'en',
  announcementAr: '',
  announcementEn: '',
  announcementEnabled: false,
  contentVersion: 0,
};

export async function publicRoutes(app: FastifyInstance): Promise<void> {
  app.get('/site/config', async (_request, reply) => {
    const t = schema.siteSettings;
    const [settings] = await db.select({
      maintenanceMode: t.maintenanceMode, registrationOpen: t.registrationOpen, defaultLocale: t.defaultLocale,
      announcementAr: t.announcementAr, announcementEn: t.announcementEn, announcementEnabled: t.announcementEnabled,
      contentVersion: t.contentVersion,
    }).from(t).where(eq(t.id, 'global'));
    const config = settings ?? defaultConfig;
    return reply.header('Cache-Control', 'no-store').send({
      ...config,
      ...(!config.announcementEnabled ? { announcementAr: '', announcementEn: '' } : {}),
      oauthProviders: googleEnabled ? ['google'] : [],
    });
  });

  app.get('/plans', async () => {
    const t = schema.plans;
    return db.select({
      slug: t.slug, nameAr: t.nameAr, nameEn: t.nameEn, descriptionAr: t.descriptionAr, descriptionEn: t.descriptionEn,
      priceMonthlyCents: t.priceMonthlyCents, priceAnnualCents: t.priceAnnualCents, currency: t.currency,
      features: t.features, quotas: t.quotas, sortOrder: t.sortOrder,
    }).from(t).where(eq(t.visible, true)).orderBy(asc(t.sortOrder), asc(t.slug));
  });

  app.get('/syllabus', async () => {
    const { syllabusNodes: t, lessons, problems } = schema;
    const lessonCounts = db.select({ topic: lessons.topicSlug, total: count().as('lesson_total') }).from(lessons)
      .where(eq(lessons.status, 'published')).groupBy(lessons.topicSlug).as('lesson_counts');
    const problemCounts = db.select({ topic: problems.topicSlug, total: count().as('total') }).from(problems)
      .where(eq(problems.status, 'published')).groupBy(problems.topicSlug).as('problem_counts');
    const nodes = await db.select({
      slug: t.slug, parentSlug: t.parentSlug, kind: t.kind, titleAr: t.titleAr, titleEn: t.titleEn,
      summaryAr: t.summaryAr, summaryEn: t.summaryEn, sortOrder: t.sortOrder, prerequisiteSlugs: t.prerequisiteSlugs,
      lessonCount: sql`coalesce(${lessonCounts.total}, 0)`.mapWith(Number),
      problemCount: sql`coalesce(${problemCounts.total}, 0)`.mapWith(Number),
    }).from(t).leftJoin(lessonCounts, eq(t.slug, lessonCounts.topic)).leftJoin(problemCounts, eq(t.slug, problemCounts.topic))
      .where(eq(t.published, true)).orderBy(asc(t.sortOrder), asc(t.slug));
    const visible = new Set(nodes.map((node) => node.slug));
    return nodes.map((node) => ({
      ...node,
      parentSlug: node.parentSlug && visible.has(node.parentSlug) ? node.parentSlug : null,
      prerequisiteSlugs: node.prerequisiteSlugs.filter((slug) => visible.has(slug)),
    }));
  });

  app.get('/changelog', async (request) => {
    const { tag } = z.object({ tag: z.enum(changelogTags).optional() }).parse(request.query);
    const t = schema.changelogEntries;
    const kind = sql<string>`lower(${t.kind})`;
    return db.select({
      slug: t.slug, tag: kind, titleAr: t.titleAr, titleEn: t.titleEn, bodyAr: t.bodyAr, bodyEn: t.bodyEn,
      publishedAt: t.publishedAt,
    }).from(t).where(and(lte(t.publishedAt, new Date()), tag ? eq(kind, tag) : inArray(kind, [...changelogTags])))
      .orderBy(desc(t.publishedAt), asc(t.slug));
  });
}
