import { eq, sql } from 'drizzle-orm';
import { db, sqlClient, schema } from '../../db/index.js';
import type { StorageAdapter } from '../storage.js';
import type { ContentStatus, ContentStore, StoredLesson, StoredProblem, StoredTopic } from './types.js';

const { syllabusNodes, lessons, problems, mediaAssets, contentRevisions, ingestionRuns, siteSettings } = schema;

function topicFields({ title, summary, ...row }: StoredTopic) {
  return { ...row, titleAr: title.ar, titleEn: title.en, summaryAr: summary.ar, summaryEn: summary.en, updatedAt: new Date() };
}
function lessonFields({ title, body, ...row }: StoredLesson) {
  return { ...row, titleAr: title.ar, titleEn: title.en, bodyAr: body.ar, bodyEn: body.en, updatedAt: new Date(), publishedAt: row.status === 'published' ? new Date() : null };
}
function problemFields({ title, ...row }: StoredProblem) {
  return { ...row, titleAr: title.ar, titleEn: title.en, updatedAt: new Date() };
}

export async function withPostgresContentStore<T>(storage: StorageAdapter, run: (store: ContentStore) => Promise<T>): Promise<T> {
  // Hold and release the session lock on one connection; the write transaction
  // uses the pool while that lock remains held.
  const connection = await sqlClient.reserve();
  type Transaction = Parameters<Parameters<typeof db.transaction>[0]>[0];
  let tx: Transaction | undefined;
  let locked = false;
  const current = () => tx ?? db;
  const unlock = async () => {
    if (!locked) return;
    await connection`select pg_advisory_unlock(82747322)`;
    locked = false;
  };
  const store: ContentStore = {
    async tryLock() {
      const [result] = await connection<{ locked: boolean }[]>`select pg_try_advisory_lock(82747322) as locked`;
      locked = result?.locked === true;
      return locked;
    },
    unlock,
    transaction: (fn) => db.transaction(async (transaction) => {
      tx = transaction;
      try { return await fn(); }
      finally { tx = undefined; }
    }),
    async listTopics() {
      return (await current().select().from(syllabusNodes)).map((row) => ({ ...row, kind: row.kind as StoredTopic['kind'], title: { ar: row.titleAr, en: row.titleEn }, summary: { ar: row.summaryAr, en: row.summaryEn } }));
    },
    async insertTopic(row) { await current().insert(syllabusNodes).values(topicFields(row)); },
    async updateTopic(row) { await current().update(syllabusNodes).set(topicFields(row)).where(eq(syllabusNodes.id, row.id)); },
    async getLesson(slug) {
      const [row] = await current().select().from(lessons).where(eq(lessons.slug, slug));
      return row ? { ...row, status: row.status as ContentStatus, title: { ar: row.titleAr, en: row.titleEn }, body: { ar: row.bodyAr, en: row.bodyEn } } : null;
    },
    async insertLesson(row) { await current().insert(lessons).values(lessonFields(row)); },
    async updateLesson(row) { await current().update(lessons).set(lessonFields(row)).where(eq(lessons.id, row.id)); },
    async getProblem(slug) {
      const [row] = await current().select().from(problems).where(eq(problems.slug, slug));
      return row ? { ...row, status: row.status as ContentStatus, track: row.track as StoredProblem['track'], title: { ar: row.titleAr, en: row.titleEn } } : null;
    },
    async insertProblem(row) { await current().insert(problems).values(problemFields(row)); },
    async updateProblem(row) { await current().update(problems).set(problemFields(row)).where(eq(problems.id, row.id)); },
    async saveRevision(row) { await current().insert(contentRevisions).values(row); },
    async getMedia(sha) {
      const [row] = await current().select().from(mediaAssets).where(eq(mediaAssets.sha256, sha));
      return row ?? null;
    },
    async insertMedia(row, bytes, thumb) {
      await storage.put(row.storageKey, bytes, row.mime);
      if (row.thumbKey && thumb) await storage.put(row.thumbKey, thumb, 'image/webp');
      await current().insert(mediaAssets).values(row);
    },
    async logRun(run) { await current().insert(ingestionRuns).values({ ...run, report: { ...run.report } }); },
    async bumpContentVersion() {
      await current().insert(siteSettings).values({ id: 'global', contentVersion: 1 }).onConflictDoUpdate({ target: siteSettings.id, set: { contentVersion: sql`${siteSettings.contentVersion} + 1`, updatedAt: new Date() } });
    },
  };
  try { return await run(store); }
  finally { try { await unlock(); } finally { connection.release(); } }
}
