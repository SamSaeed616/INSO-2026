import { mkdtemp, readFile, rm, writeFile, mkdir } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { randomUUID } from 'node:crypto';
import { ZodError } from 'zod';
import { searchBlob } from '../search.js';
import { findAssetRefs, processAsset, rewriteAssetRefs, unknownCustomTags } from './assets.js';
import { contentHash } from './canonicalize.js';
import { detectCycle, missingPrereqs } from './cycles.js';
import { loadPackDir, splitLocales, type LoadedPack } from './load.js';
import { mathIssues } from './mathcheck.js';
import type { ContentStatus, ContentStore, DiffRow, IngestionReport, Issue, StoredLesson, StoredProblem, StoredTopic } from './types.js';
import { unpackZip } from './zip.js';

export interface IngestOptions {
  source: string;
  store: ContentStore;
  dryRun: boolean;
  publish: boolean;
  actorId?: string | null;
}

export async function ingestSource(options: IngestOptions): Promise<IngestionReport> {
  const prepared = await materialize(options.source);
  try {
    return await ingestDirectory({ ...options, root: prepared.dir });
  } finally {
    if (prepared.cleanup) await prepared.cleanup();
  }
}

async function materialize(source: string): Promise<{ dir: string; cleanup: (() => Promise<void>) | null }> {
  const abs = path.resolve(source);
  if (abs.endsWith('.zip')) {
    const dir = await mkdtemp(path.join(os.tmpdir(), 'inso-pack-'));
    await unpackZip(await readFile(abs), dir);
    return { dir, cleanup: () => rm(dir, { recursive: true, force: true }) };
  }
  if (abs.endsWith('.md') || abs.endsWith('.json')) {
    const dir = await mkdtemp(path.join(os.tmpdir(), 'inso-pack-'));
    const slug = path.basename(abs).replace(/\.(md|json)$/, '').toLowerCase().replace(/[^a-z0-9-]/g, '') || 'item';
    await mkdir(path.join(dir, abs.endsWith('.md') ? 'lessons' : 'problems'), { recursive: true });
    await writeFile(path.join(dir, 'manifest.json'), JSON.stringify({
      packId: `file-${slug}`.slice(0, 64),
      schemaVersion: 1,
      packVersion: '0.0.0',
      title: { en: slug, ar: slug },
      author: '',
      tags: ['single-file'],
      minAppVersion: '1.0.0',
    }, null, 2));
    await writeFile(path.join(dir, abs.endsWith('.md') ? `lessons/${slug}.md` : `problems/${slug}.json`), await readFile(abs));
    return { dir, cleanup: () => rm(dir, { recursive: true, force: true }) };
  }
  return { dir: abs, cleanup: null };
}

async function ingestDirectory(options: IngestOptions & { root: string }): Promise<IngestionReport> {
  const locked = await options.store.tryLock();
  if (!locked) throw new Error('INGEST_LOCKED');
  try {
    const report = await inspect(options.root, options.store, options.publish);
    report.dryRun = options.dryRun;
    if (options.dryRun) return report;
    if (report.errors.length) {
      report.status = 'failed';
      await options.store.logRun({ packId: report.packId, dryRun: false, status: 'failed', report, actorId: options.actorId ?? null });
      return report;
    }
    try {
      await options.store.transaction(async () => {
        await apply(report, options.store);
        await options.store.bumpContentVersion();
      });
      report.status = 'ok';
      await options.store.logRun({ packId: report.packId, dryRun: false, status: 'success', report, actorId: options.actorId ?? null });
    } catch (error) {
      report.status = 'failed';
      report.errors.push({ severity: 'error', code: 'APPLY_FAILED', file: '', field: '', message: error instanceof Error ? error.message : 'APPLY_FAILED' });
      await options.store.logRun({ packId: report.packId, dryRun: false, status: 'failed', report, actorId: options.actorId ?? null });
    }
    return report;
  } finally {
    await options.store.unlock();
  }
}

interface Planned {
  report: IngestionReport;
  topics: StoredTopic[];
  lessons: StoredLesson[];
  problems: StoredProblem[];
  media: { sha256: string; mime: string; width: number | null; height: number | null; bytes: number; originalName: string; bytesBuf: Buffer; thumb: Buffer | null; action: DiffRow['action'] }[];
  revisions: { entityType: 'lesson' | 'problem' | 'syllabus'; entityId: string; version: number; snapshot: Record<string, unknown>; contentHash: string }[];
}

async function inspect(root: string, store: ContentStore, publish: boolean): Promise<IngestionReport> {
  const planned = await plan(root, store, publish);
  return planned;
}

async function apply(report: IngestionReport, store: ContentStore): Promise<void> {
  const planned = report as IngestionReport & { __plan?: Planned };
  if (!planned.__plan) return;
  for (const media of planned.__plan.media) {
    if (media.action === 'create') {
      await store.insertMedia({
        sha256: media.sha256,
        mime: media.mime,
        width: media.width,
        height: media.height,
        bytes: media.bytes,
        storageKey: `media/${media.sha256}`,
        thumbKey: media.thumb ? `media/${media.sha256}-thumb` : null,
        originalName: media.originalName,
      }, media.bytesBuf, media.thumb);
    }
  }
  for (const topic of planned.__plan.topics) {
    const existing = (await store.listTopics()).find((row) => row.slug === topic.slug);
    if (!existing) await store.insertTopic(topic);
    else if (existing.contentHash !== topic.contentHash) await store.updateTopic({ ...topic, id: existing.id });
  }
  for (const rev of planned.__plan.revisions) await store.saveRevision(rev);
  for (const lesson of planned.__plan.lessons) {
    const existing = await store.getLesson(lesson.slug);
    if (!existing) await store.insertLesson(lesson);
    else if (existing.contentHash !== lesson.contentHash) await store.updateLesson({ ...lesson, id: existing.id });
  }
  for (const problem of planned.__plan.problems) {
    const existing = await store.getProblem(problem.slug);
    if (!existing) await store.insertProblem(problem);
    else if (existing.contentHash !== problem.contentHash) await store.updateProblem({ ...problem, id: existing.id });
  }
}

async function plan(root: string, store: ContentStore, publish: boolean): Promise<IngestionReport & { __plan: Planned }> {
  const errors: Issue[] = [];
  const warnings: Issue[] = [];
  let pack: LoadedPack;
  try {
    pack = await loadPackDir(root);
  } catch (error) {
    const message = error instanceof ZodError ? error.issues.map((i) => `${i.path.join('.')}: ${i.message}`).join('; ') : (error instanceof Error ? error.message : 'PACK');
    const report = emptyReport('invalid', errors, warnings);
    report.errors.push({ severity: 'error', code: 'SCHEMA', file: 'manifest.json', field: '', message });
    report.status = 'failed';
    const planned = blankPlan(report);
    return Object.assign(report, { __plan: planned });
  }
  const report = emptyReport(pack.manifest.packId, errors, warnings);
  if (!pack.manifest.title.ar && !pack.manifest.title.en) {
    errors.push({ severity: 'error', code: 'TITLE', file: 'manifest.json', field: 'title', message: 'At least one locale title is required' });
  }

  const dbTopics = await store.listTopics();
  const topicSlugSet = new Set(dbTopics.map((t) => t.slug));
  for (const node of pack.syllabus) topicSlugSet.add(node.slug);

  const graphMap = new Map<string, { slug: string; prerequisiteSlugs: string[] }>();
  for (const topic of dbTopics) graphMap.set(topic.slug, { slug: topic.slug, prerequisiteSlugs: topic.prerequisiteSlugs });
  for (const node of pack.syllabus) graphMap.set(node.slug, { slug: node.slug, prerequisiteSlugs: node.prerequisiteSlugs ?? [] });
  const graph = [...graphMap.values()];
  for (const missing of missingPrereqs(graph)) {
    errors.push({ severity: 'error', code: 'MISSING_PREREQ', file: 'syllabus.json', field: missing.slug, message: `Unknown prerequisite ${missing.missing}` });
  }
  const cycle = detectCycle(graph);
  if (cycle) errors.push({ severity: 'error', code: 'CYCLE', file: 'syllabus.json', field: cycle.join(' -> '), message: 'Prerequisite cycle' });

  const texts: { file: string; field: string; text: string }[] = [];
  for (const lesson of pack.lessons) {
    texts.push({ file: lesson.file, field: 'body.ar', text: lesson.body.ar }, { file: lesson.file, field: 'body.en', text: lesson.body.en });
    if (!lesson.body.ar || !lesson.body.en) warnings.push({ severity: 'warning', code: 'MISSING_LOCALE_TRANSLATION', file: lesson.file, field: 'body', message: 'One locale is empty' });
    if (!topicSlugSet.has(lesson.meta.topicSlug)) errors.push({ severity: 'error', code: 'TOPIC', file: lesson.file, field: 'topicSlug', message: `Unknown topic ${lesson.meta.topicSlug}` });
  }
  for (const problem of pack.problems) {
    const blob = JSON.stringify(problem.data);
    texts.push({ file: problem.file, field: 'problem', text: blob });
    if (!problem.data.title.ar || !problem.data.title.en) warnings.push({ severity: 'warning', code: 'MISSING_LOCALE_TRANSLATION', file: problem.file, field: 'title', message: 'One locale is empty' });
    if (!topicSlugSet.has(problem.data.topicSlug)) errors.push({ severity: 'error', code: 'TOPIC', file: problem.file, field: 'topicSlug', message: `Unknown topic ${problem.data.topicSlug}` });
    for (const part of problem.data.parts) {
      const rubricSum = (part.rubric ?? []).reduce((sum, item) => sum + item.points, 0);
      if (part.maxPoints != null && (part.rubric?.length ?? 0) > 0 && Math.abs(rubricSum - part.maxPoints) > 1e-6) {
        errors.push({ severity: 'error', code: 'RUBRIC_SUM', file: problem.file, field: part.key, message: 'Rubric points must equal maxPoints' });
      }
      if ((part.answer?.tolerancePercent ?? 0) < 0) {
        errors.push({ severity: 'error', code: 'TOLERANCE', file: problem.file, field: part.key, message: 'tolerancePercent must be >= 0' });
      }
      for (const figure of part.figures ?? []) {
        if (!figure.startsWith('assets/') || figure.includes('..')) {
          errors.push({ severity: 'error', code: 'FIGURE_PATH', file: problem.file, field: part.key, message: figure });
        }
      }
    }
  }
  for (const node of pack.syllabus) {
    texts.push({ file: 'syllabus.json', field: node.slug, text: `${node.title.ar ?? ''} ${node.title.en ?? ''} ${node.summary?.ar ?? ''} ${node.summary?.en ?? ''}` });
    if (!node.title.ar || !node.title.en) warnings.push({ severity: 'warning', code: 'MISSING_LOCALE_TRANSLATION', file: 'syllabus.json', field: node.slug, message: 'One locale is empty' });
  }

  for (const item of texts) {
    for (const issue of mathIssues(item.text)) {
      const unsupported = issue.message.startsWith('UNSUPPORTED_MACRO');
      errors.push({
        severity: 'error',
        code: unsupported ? 'UNSUPPORTED_MACRO' : 'KATEX',
        file: item.file,
        field: item.field,
        message: issue.message,
      });
    }
    for (const tag of unknownCustomTags(item.text)) {
      errors.push({ severity: 'error', code: 'TAG', file: item.file, field: item.field, message: `Unknown tag ${tag}` });
    }
  }

  const referenced = new Set<string>();
  for (const item of texts) for (const ref of findAssetRefs(item.text)) referenced.add(ref);
  const available = new Map(pack.assets.map((asset) => [asset.rel, asset.abs]));
  for (const ref of referenced) {
    if (!available.has(ref)) errors.push({ severity: 'error', code: 'MISSING_ASSET', file: ref, field: 'assets', message: 'Referenced asset is missing' });
  }
  for (const asset of pack.assets) {
    if (!referenced.has(asset.rel)) warnings.push({ severity: 'warning', code: 'UNREFERENCED_ASSET', file: asset.rel, field: 'assets', message: 'Asset is not referenced' });
  }

  const processed = new Map<string, Awaited<ReturnType<typeof processAsset>>>();
  if (!errors.length) {
    for (const ref of referenced) {
      const abs = available.get(ref);
      if (!abs) continue;
      try {
        processed.set(ref, await processAsset(ref, abs));
      } catch (error) {
        errors.push({ severity: 'error', code: 'ASSET', file: ref, field: 'bytes', message: error instanceof Error ? error.message : 'ASSET' });
      }
    }
  }
  const hashByRel = new Map([...processed.entries()].map(([rel, asset]) => [rel, asset.sha256]));

  const revisions: Planned['revisions'] = [];
  const plannedTopics: StoredTopic[] = [];
  for (const node of pack.syllabus) {
    const record: StoredTopic = {
      id: randomUUID(),
      slug: node.slug,
      parentSlug: node.parentSlug ?? null,
      kind: node.kind,
      title: { ar: node.title.ar ?? '', en: node.title.en ?? '' },
      summary: { ar: node.summary?.ar ?? '', en: node.summary?.en ?? '' },
      sortOrder: node.sortOrder ?? 0,
      prerequisiteSlugs: node.prerequisiteSlugs ?? [],
      published: publish ? true : Boolean(node.published),
      contentHash: '',
      searchText: searchBlob([node.title.ar, node.title.en, node.summary?.ar, node.summary?.en]),
    };
    const linked = findAssetRefs(JSON.stringify(record)).map((rel) => hashByRel.get(rel) ?? '');
    record.contentHash = contentHash({ ...record, id: undefined, contentHash: undefined, linked });
    const existing = dbTopics.find((row) => row.slug === node.slug);
    const action = pushDiff(report, 'syllabus', node.slug, 'syllabus.json', existing?.contentHash, record.contentHash);
    if (action === 'update' && existing) {
      revisions.push({ entityType: 'syllabus', entityId: existing.id, version: 1, snapshot: existing as unknown as Record<string, unknown>, contentHash: existing.contentHash });
      record.id = existing.id;
    } else if (existing) record.id = existing.id;
    if (action !== 'skip') plannedTopics.push(record);
  }

  const plannedLessons: StoredLesson[] = [];
  for (const lesson of pack.lessons) {
    const body = {
      ar: rewriteAssetRefs(lesson.body.ar, hashByRel),
      en: rewriteAssetRefs(lesson.body.en, hashByRel),
    };
    const status = statusFor(lesson.meta.status, publish);
    const linked = [...findAssetRefs(lesson.body.ar), ...findAssetRefs(lesson.body.en)].map((rel) => hashByRel.get(rel) ?? '');
    const record: StoredLesson = {
      id: randomUUID(),
      slug: lesson.meta.slug,
      topicSlug: lesson.meta.topicSlug,
      title: { ar: lesson.meta.title.ar ?? '', en: lesson.meta.title.en ?? '' },
      body,
      status,
      version: 1,
      contentHash: '',
      searchText: searchBlob([lesson.meta.title.ar, lesson.meta.title.en, body.ar, body.en]),
    };
    record.contentHash = contentHash({ ...record, id: undefined, version: undefined, contentHash: undefined, linked });
    const existing = await store.getLesson(record.slug);
    const action = pushDiff(report, 'lesson', record.slug, lesson.file, existing?.contentHash, record.contentHash);
    if (action === 'update' && existing) {
      revisions.push({ entityType: 'lesson', entityId: existing.id, version: existing.version, snapshot: existing as unknown as Record<string, unknown>, contentHash: existing.contentHash });
      record.id = existing.id;
      record.version = existing.version + 1;
    } else if (action === 'skip' && existing) {
      record.id = existing.id;
    }
    if (action !== 'skip') plannedLessons.push(record);
  }

  const plannedProblems: StoredProblem[] = [];
  for (const problem of pack.problems) {
    const parts = problem.data.parts.map((part) => {
      const json = JSON.stringify(part);
      return JSON.parse(rewriteAssetRefs(json, hashByRel)) as Record<string, unknown> & { maxPoints: number };
    });
    for (const part of parts) {
      const rubric = Array.isArray(part.rubric) ? part.rubric as { points?: number }[] : [];
      const rubricSum = rubric.reduce((sum, item) => sum + (item.points ?? 0), 0);
      if (part.maxPoints == null) part.maxPoints = rubric.length ? rubricSum : 1;
    }
    const maxPoints = parts.reduce((sum, part) => sum + Number(part.maxPoints ?? 0), 0);
    const status = statusFor(problem.data.status, publish);
    const record: StoredProblem = {
      id: randomUUID(),
      slug: problem.data.slug,
      topicSlug: problem.data.topicSlug,
      track: problem.data.track,
      year: problem.data.year ?? null,
      difficulty: problem.data.difficulty,
      title: { ar: problem.data.title.ar ?? '', en: problem.data.title.en ?? '' },
      parts,
      status,
      version: 1,
      contentHash: '',
      searchText: searchBlob([problem.data.title.ar, problem.data.title.en, JSON.stringify(parts)]),
      maxPoints,
    };
    const linked = findAssetRefs(JSON.stringify(problem.data)).map((rel) => hashByRel.get(rel) ?? '');
    record.contentHash = contentHash({ ...record, id: undefined, version: undefined, contentHash: undefined, linked });
    const existing = await store.getProblem(record.slug);
    const action = pushDiff(report, 'problem', record.slug, problem.file, existing?.contentHash, record.contentHash);
    if (action === 'update' && existing) {
      revisions.push({ entityType: 'problem', entityId: existing.id, version: existing.version, snapshot: existing as unknown as Record<string, unknown>, contentHash: existing.contentHash });
      record.id = existing.id;
      record.version = existing.version + 1;
    }
    if (action !== 'skip') plannedProblems.push(record);
  }

  const media = [];
  for (const asset of processed.values()) {
    const existing = await store.getMedia(asset.sha256);
    const action: DiffRow['action'] = existing ? 'skip' : 'create';
    report.assets.push({ path: asset.rel, sha256: asset.sha256, mime: asset.mime });
    pushDiff(report, 'asset', asset.sha256.slice(0, 12), asset.rel, existing ? asset.sha256 : undefined, asset.sha256);
    media.push({
      sha256: asset.sha256,
      mime: asset.mime,
      width: asset.width,
      height: asset.height,
      bytes: asset.bytes.length,
      originalName: path.basename(asset.rel),
      bytesBuf: asset.bytes,
      thumb: asset.thumb,
      action,
    });
  }

  report.status = errors.length ? 'failed' : 'ok';
  const __plan: Planned = { report, topics: plannedTopics, lessons: plannedLessons, problems: plannedProblems, media, revisions };
  return Object.assign(report, { __plan });
}

function statusFor(given: ContentStatus | undefined, publish: boolean): ContentStatus {
  if (given === 'archived') return 'archived';
  if (publish) return 'published';
  return given ?? 'draft';
}

function pushDiff(report: IngestionReport, entity: DiffRow['entity'], slug: string, file: string, previous: string | undefined, next: string): DiffRow['action'] {
  const action: DiffRow['action'] = previous == null ? 'create' : previous === next ? 'skip' : 'update';
  const row = { entity, slug, action, file };
  if (action === 'create') report.created.push(row);
  else if (action === 'update') report.updated.push(row);
  else report.skipped.push(row);
  return action;
}

function emptyReport(packId: string, errors: Issue[], warnings: Issue[]): IngestionReport {
  return { packId, dryRun: false, status: 'ok', created: [], updated: [], skipped: [], errors, warnings, assets: [] };
}

function blankPlan(report: IngestionReport): Planned {
  return { report, topics: [], lessons: [], problems: [], media: [], revisions: [] };
}

export { splitLocales };
