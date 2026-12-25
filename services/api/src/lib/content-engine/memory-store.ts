import { randomUUID } from 'node:crypto';
import type { ContentStore, IngestionReport, RevisionRecord, StoredLesson, StoredMedia, StoredProblem, StoredTopic } from './types.js';

interface Snapshot {
  topics: StoredTopic[];
  lessons: StoredLesson[];
  problems: StoredProblem[];
  media: StoredMedia[];
  revisions: RevisionRecord[];
  version: number;
  runs: number;
}

export class MemoryContentStore implements ContentStore {
  topics: StoredTopic[] = [];
  lessons: StoredLesson[] = [];
  problems: StoredProblem[] = [];
  media: StoredMedia[] = [];
  revisions: RevisionRecord[] = [];
  blobs = new Map<string, Buffer>();
  version = 0;
  runs: { status: string; report: IngestionReport }[] = [];
  locked = false;
  failLock = false;

  async tryLock(): Promise<boolean> {
    if (this.failLock || this.locked) return false;
    this.locked = true;
    return true;
  }

  async unlock(): Promise<void> {
    this.locked = false;
  }

  private snap(): Snapshot {
    return structuredClone({
      topics: this.topics,
      lessons: this.lessons,
      problems: this.problems,
      media: this.media,
      revisions: this.revisions,
      version: this.version,
      runs: this.runs.length,
    });
  }

  async transaction<T>(fn: () => Promise<T>): Promise<T> {
    const backup = this.snap();
    try {
      return await fn();
    } catch (error) {
      this.topics = backup.topics;
      this.lessons = backup.lessons;
      this.problems = backup.problems;
      this.media = backup.media;
      this.revisions = backup.revisions;
      this.version = backup.version;
      this.runs = this.runs.slice(0, backup.runs);
      throw error;
    }
  }

  async listTopics(): Promise<StoredTopic[]> {
    return this.topics;
  }

  async insertTopic(row: StoredTopic): Promise<void> {
    this.topics.push({ ...row, id: row.id || randomUUID() });
  }

  async updateTopic(row: StoredTopic): Promise<void> {
    const idx = this.topics.findIndex((t) => t.slug === row.slug);
    if (idx >= 0) this.topics[idx] = { ...row, id: this.topics[idx]!.id };
  }

  async getLesson(slug: string): Promise<StoredLesson | null> {
    return this.lessons.find((l) => l.slug === slug) ?? null;
  }

  async insertLesson(row: StoredLesson): Promise<void> {
    this.lessons.push(row);
  }

  async updateLesson(row: StoredLesson): Promise<void> {
    const idx = this.lessons.findIndex((l) => l.id === row.id);
    if (idx >= 0) this.lessons[idx] = row;
  }

  async getProblem(slug: string): Promise<StoredProblem | null> {
    return this.problems.find((p) => p.slug === slug) ?? null;
  }

  async insertProblem(row: StoredProblem): Promise<void> {
    this.problems.push(row);
  }

  async updateProblem(row: StoredProblem): Promise<void> {
    const idx = this.problems.findIndex((p) => p.id === row.id);
    if (idx >= 0) this.problems[idx] = row;
  }

  async saveRevision(row: RevisionRecord): Promise<void> {
    this.revisions.push(row);
  }

  async getMedia(sha: string): Promise<StoredMedia | null> {
    return this.media.find((m) => m.sha256 === sha) ?? null;
  }

  async insertMedia(row: StoredMedia, bytes: Buffer, thumb: Buffer | null): Promise<void> {
    if (!this.media.some((m) => m.sha256 === row.sha256)) this.media.push(row);
    this.blobs.set(row.storageKey, bytes);
    if (thumb && row.thumbKey) this.blobs.set(row.thumbKey, thumb);
  }

  async logRun(run: { status: string; report: IngestionReport }): Promise<void> {
    this.runs.push({ status: run.status, report: run.report });
  }

  async bumpContentVersion(): Promise<void> {
    this.version += 1;
  }
}
