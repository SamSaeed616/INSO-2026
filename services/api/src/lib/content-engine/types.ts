export type ContentStatus = 'draft' | 'review' | 'published' | 'archived';

export interface LocalizedText {
  ar: string;
  en: string;
}

export interface StoredTopic {
  id: string;
  slug: string;
  parentSlug: string | null;
  kind: 'unit' | 'topic';
  title: LocalizedText;
  summary: LocalizedText;
  sortOrder: number;
  prerequisiteSlugs: string[];
  published: boolean;
  contentHash: string;
  searchText: string;
}

export interface StoredLesson {
  id: string;
  slug: string;
  topicSlug: string;
  title: LocalizedText;
  body: LocalizedText;
  status: ContentStatus;
  version: number;
  contentHash: string;
  searchText: string;
}

export interface StoredProblem {
  id: string;
  slug: string;
  topicSlug: string;
  track: 'theory' | 'experimental';
  year: number | null;
  difficulty: number;
  title: LocalizedText;
  parts: Record<string, unknown>[];
  status: ContentStatus;
  version: number;
  contentHash: string;
  searchText: string;
  maxPoints: number;
}

export interface StoredMedia {
  sha256: string;
  mime: string;
  width: number | null;
  height: number | null;
  bytes: number;
  storageKey: string;
  thumbKey: string | null;
  originalName: string;
}

export interface RevisionRecord {
  entityType: 'lesson' | 'problem' | 'syllabus';
  entityId: string;
  version: number;
  snapshot: Record<string, unknown>;
  contentHash: string;
}

export interface Issue {
  severity: 'error' | 'warning';
  code: string;
  file: string;
  field: string;
  message: string;
}

export interface DiffRow {
  entity: 'syllabus' | 'lesson' | 'problem' | 'asset';
  slug: string;
  action: 'create' | 'update' | 'skip';
  file: string;
}

export interface IngestionReport {
  packId: string;
  dryRun: boolean;
  status: 'ok' | 'failed';
  created: DiffRow[];
  updated: DiffRow[];
  skipped: DiffRow[];
  errors: Issue[];
  warnings: Issue[];
  assets: { path: string; sha256: string; mime: string }[];
}

export interface ContentStore {
  tryLock(): Promise<boolean>;
  unlock(): Promise<void>;
  transaction<T>(fn: () => Promise<T>): Promise<T>;
  listTopics(): Promise<StoredTopic[]>;
  insertTopic(row: StoredTopic): Promise<void>;
  updateTopic(row: StoredTopic): Promise<void>;
  getLesson(slug: string): Promise<StoredLesson | null>;
  insertLesson(row: StoredLesson): Promise<void>;
  updateLesson(row: StoredLesson): Promise<void>;
  getProblem(slug: string): Promise<StoredProblem | null>;
  insertProblem(row: StoredProblem): Promise<void>;
  updateProblem(row: StoredProblem): Promise<void>;
  saveRevision(row: RevisionRecord): Promise<void>;
  getMedia(sha: string): Promise<StoredMedia | null>;
  insertMedia(row: StoredMedia, bytes: Buffer, thumb: Buffer | null): Promise<void>;
  logRun(run: { packId: string; dryRun: boolean; status: string; report: IngestionReport; actorId: string | null }): Promise<void>;
  bumpContentVersion(): Promise<void>;
}
