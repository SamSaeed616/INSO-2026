import { sql } from 'drizzle-orm';
import {
  boolean,
  index,
  integer,
  jsonb,
  pgSequence,
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
} from 'drizzle-orm/pg-core';

const ts = (name: string) => timestamp(name, { withTimezone: true }).notNull().defaultNow();

export const users = pgTable('users', {
  id: uuid('id').primaryKey().defaultRandom(),
  email: text('email').notNull(),
  name: text('name').notNull(),
  passwordHash: text('password_hash').notNull(),
  googleSubject: text('google_subject'),
  role: text('role').notNull().default('STUDENT'),
  locale: text('locale').notNull().default('en'),
  theme: text('theme').notNull().default('system'),
  emailVerifiedAt: timestamp('email_verified_at', { withTimezone: true }),
  mustChangePassword: boolean('must_change_password').notNull().default(false),
  suspendedAt: timestamp('suspended_at', { withTimezone: true }),
  planId: uuid('plan_id'),
  planExpiresAt: timestamp('plan_expires_at', { withTimezone: true }),
  totpSecret: text('totp_secret'),
  totpEnabled: boolean('totp_enabled').notNull().default(false),
  aiVisionOptIn: boolean('ai_vision_opt_in').notNull().default(false),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('users_email_uq').on(t.email), uniqueIndex('users_google_subject_uq').on(t.googleSubject)]);

export const sessions = pgTable('sessions', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  tokenHash: text('token_hash').notNull(),
  userAgent: text('user_agent').notNull().default(''),
  ipHash: text('ip_hash').notNull().default(''),
  expiresAt: timestamp('expires_at', { withTimezone: true }).notNull(),
  revokedAt: timestamp('revoked_at', { withTimezone: true }),
  createdAt: ts('created_at'),
  lastSeenAt: ts('last_seen_at'),
}, (t) => [uniqueIndex('sessions_token_hash_uq').on(t.tokenHash), index('sessions_user_idx').on(t.userId)]);

export const emailTokens = pgTable('email_tokens', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  purpose: text('purpose').notNull(),
  tokenHash: text('token_hash').notNull(),
  expiresAt: timestamp('expires_at', { withTimezone: true }).notNull(),
  usedAt: timestamp('used_at', { withTimezone: true }),
  createdAt: ts('created_at'),
}, (t) => [uniqueIndex('email_tokens_hash_uq').on(t.tokenHash)]);

export const plans = pgTable('plans', {
  id: uuid('id').primaryKey().defaultRandom(),
  slug: text('slug').notNull(),
  nameAr: text('name_ar').notNull().default(''),
  nameEn: text('name_en').notNull().default(''),
  descriptionAr: text('description_ar').notNull().default(''),
  descriptionEn: text('description_en').notNull().default(''),
  priceMonthlyCents: integer('price_monthly_cents').notNull().default(0),
  priceAnnualCents: integer('price_annual_cents').notNull().default(0),
  currency: text('currency').notNull().default('USD'),
  visible: boolean('visible').notNull().default(true),
  features: jsonb('features').$type<{ ar: string; en: string }[]>().notNull().default(sql`'[]'::jsonb`),
  quotas: jsonb('quotas').$type<Record<string, number | boolean>>().notNull().default(sql`'{}'::jsonb`),
  sortOrder: integer('sort_order').notNull().default(0),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('plans_slug_uq').on(t.slug)]);

export const coupons = pgTable('coupons', {
  id: uuid('id').primaryKey().defaultRandom(),
  code: text('code').notNull(),
  planId: uuid('plan_id').notNull().references(() => plans.id),
  durationDays: integer('duration_days').notNull(),
  maxUses: integer('max_uses').notNull().default(1),
  uses: integer('uses').notNull().default(0),
  expiresAt: timestamp('expires_at', { withTimezone: true }),
  revokedAt: timestamp('revoked_at', { withTimezone: true }),
  createdAt: ts('created_at'),
}, (t) => [uniqueIndex('coupons_code_uq').on(t.code)]);

export const couponRedemptions = pgTable('coupon_redemptions', {
  id: uuid('id').primaryKey().defaultRandom(),
  couponId: uuid('coupon_id').notNull().references(() => coupons.id, { onDelete: 'cascade' }),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  createdAt: ts('created_at'),
}, (t) => [uniqueIndex('coupon_redemptions_once').on(t.couponId, t.userId)]);

export const cohorts = pgTable('cohorts', {
  id: uuid('id').primaryKey().defaultRandom(),
  ownerId: uuid('owner_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  name: text('name').notNull(),
  inviteCode: text('invite_code').notNull(),
  createdAt: ts('created_at'),
}, (t) => [uniqueIndex('cohorts_code_uq').on(t.inviteCode)]);

export const cohortMembers = pgTable('cohort_members', {
  id: uuid('id').primaryKey().defaultRandom(),
  cohortId: uuid('cohort_id').notNull().references(() => cohorts.id, { onDelete: 'cascade' }),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  shareProgress: boolean('share_progress').notNull().default(false),
  joinedAt: ts('joined_at'),
}, (t) => [uniqueIndex('cohort_members_once').on(t.cohortId, t.userId)]);

export const syllabusNodes = pgTable('syllabus_nodes', {
  id: uuid('id').primaryKey().defaultRandom(),
  slug: text('slug').notNull(),
  parentSlug: text('parent_slug'),
  kind: text('kind').notNull(),
  titleAr: text('title_ar').notNull().default(''),
  titleEn: text('title_en').notNull().default(''),
  summaryAr: text('summary_ar').notNull().default(''),
  summaryEn: text('summary_en').notNull().default(''),
  sortOrder: integer('sort_order').notNull().default(0),
  prerequisiteSlugs: jsonb('prerequisite_slugs').$type<string[]>().notNull().default(sql`'[]'::jsonb`),
  published: boolean('published').notNull().default(false),
  contentHash: text('content_hash').notNull().default(''),
  searchText: text('search_text').notNull().default(''),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('syllabus_slug_uq').on(t.slug)]);

export const lessons = pgTable('lessons', {
  id: uuid('id').primaryKey().defaultRandom(),
  slug: text('slug').notNull(),
  topicSlug: text('topic_slug').notNull(),
  titleAr: text('title_ar').notNull().default(''),
  titleEn: text('title_en').notNull().default(''),
  bodyAr: text('body_ar').notNull().default(''),
  bodyEn: text('body_en').notNull().default(''),
  status: text('status').notNull().default('draft'),
  version: integer('version').notNull().default(1),
  contentHash: text('content_hash').notNull().default(''),
  searchText: text('search_text').notNull().default(''),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
  publishedAt: timestamp('published_at', { withTimezone: true }),
}, (t) => [uniqueIndex('lessons_slug_uq').on(t.slug), index('lessons_search_idx').on(t.searchText)]);

export const lessonProgress = pgTable('lesson_progress', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  lessonId: uuid('lesson_id').notNull().references(() => lessons.id, { onDelete: 'cascade' }),
  progress: integer('progress').notNull().default(0),
  completed: boolean('completed').notNull().default(false),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('lesson_progress_once').on(t.userId, t.lessonId)]);

export const problems = pgTable('problems', {
  id: uuid('id').primaryKey().defaultRandom(),
  slug: text('slug').notNull(),
  topicSlug: text('topic_slug').notNull(),
  track: text('track').notNull().default('theory'),
  year: integer('year'),
  difficulty: integer('difficulty').notNull().default(1),
  titleAr: text('title_ar').notNull().default(''),
  titleEn: text('title_en').notNull().default(''),
  parts: jsonb('parts').$type<Record<string, unknown>[]>().notNull().default(sql`'[]'::jsonb`),
  status: text('status').notNull().default('draft'),
  version: integer('version').notNull().default(1),
  contentHash: text('content_hash').notNull().default(''),
  searchText: text('search_text').notNull().default(''),
  maxPoints: integer('max_points').notNull().default(0),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('problems_slug_uq').on(t.slug), index('problems_search_idx').on(t.searchText)]);

export const problemAttempts = pgTable('problem_attempts', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  problemId: uuid('problem_id').notNull().references(() => problems.id, { onDelete: 'cascade' }),
  partResults: jsonb('part_results').$type<Record<string, unknown>[]>().notNull().default(sql`'[]'::jsonb`),
  hintsUsed: integer('hints_used').notNull().default(0),
  errorTags: jsonb('error_tags').$type<string[]>().notNull().default(sql`'[]'::jsonb`),
  selfScore: integer('self_score').notNull().default(0),
  maxScore: integer('max_score').notNull().default(0),
  answerPayload: jsonb('answer_payload').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  createdAt: ts('created_at'),
});

export const problemHintViews = pgTable('problem_hint_views', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  problemId: uuid('problem_id').notNull().references(() => problems.id, { onDelete: 'cascade' }),
  partKey: text('part_key').notNull(),
  level: integer('level').notNull(),
  createdAt: ts('created_at'),
});

export const mistakeVault = pgTable('mistake_vault', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  problemId: uuid('problem_id').notNull().references(() => problems.id, { onDelete: 'cascade' }),
  attemptId: uuid('attempt_id'),
  errorTags: jsonb('error_tags').$type<string[]>().notNull().default(sql`'[]'::jsonb`),
  resolved: boolean('resolved').notNull().default(false),
  note: text('note').notNull().default(''),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
});

export const spacedRepetitionItems = pgTable('spaced_repetition_items', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  problemId: uuid('problem_id').notNull().references(() => problems.id, { onDelete: 'cascade' }),
  easeFactor: integer('ease_factor_milli').notNull().default(2500),
  intervalDays: integer('interval_days').notNull().default(0),
  repetitions: integer('repetitions').notNull().default(0),
  nextReviewAt: timestamp('next_review_at', { withTimezone: true }).notNull().defaultNow(),
  lastQuality: integer('last_quality'),
  lapses: integer('lapses').notNull().default(0),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('sm2_user_problem').on(t.userId, t.problemId)]);

export const examBlueprints = pgTable('exam_blueprints', {
  id: uuid('id').primaryKey().defaultRandom(),
  slug: text('slug').notNull(),
  titleAr: text('title_ar').notNull().default(''),
  titleEn: text('title_en').notNull().default(''),
  durationMinutes: integer('duration_minutes').notNull().default(60),
  sections: jsonb('sections').$type<Record<string, unknown>[]>().notNull().default(sql`'[]'::jsonb`),
  published: boolean('published').notNull().default(false),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('blueprints_slug_uq').on(t.slug)]);

export const examSessions = pgTable('exam_sessions', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  blueprintId: uuid('blueprint_id'),
  config: jsonb('config').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  answers: jsonb('answers').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  status: text('status').notNull().default('active'),
  navigation: text('navigation').notNull().default('free'),
  startedAt: ts('started_at'),
  endsAt: timestamp('ends_at', { withTimezone: true }).notNull(),
  lastSavedAt: ts('last_saved_at'),
  submittedAt: timestamp('submitted_at', { withTimezone: true }),
  report: jsonb('report').$type<Record<string, unknown>>(),
});

export const notes = pgTable('notes', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  lessonId: uuid('lesson_id'),
  problemId: uuid('problem_id'),
  body: text('body').notNull(),
  anchor: text('anchor').notNull().default(''),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
});

export const bookmarks = pgTable('bookmarks', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  entityType: text('entity_type').notNull(),
  entityId: uuid('entity_id').notNull(),
  createdAt: ts('created_at'),
}, (t) => [uniqueIndex('bookmarks_once').on(t.userId, t.entityType, t.entityId)]);

export const labSessions = pgTable('lab_sessions', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  labKey: text('lab_key').notNull(),
  title: text('title').notNull().default(''),
  payload: jsonb('payload').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
});

export const mediaAssets = pgTable('media_assets', {
  id: uuid('id').primaryKey().defaultRandom(),
  sha256: text('sha256').notNull(),
  mime: text('mime').notNull(),
  width: integer('width'),
  height: integer('height'),
  bytes: integer('bytes').notNull(),
  storageKey: text('storage_key').notNull(),
  thumbKey: text('thumb_key'),
  originalName: text('original_name').notNull().default(''),
  createdAt: ts('created_at'),
}, (t) => [uniqueIndex('media_sha_uq').on(t.sha256)]);

export const contentRevisions = pgTable('content_revisions', {
  id: uuid('id').primaryKey().defaultRandom(),
  entityType: text('entity_type').notNull(),
  entityId: uuid('entity_id').notNull(),
  version: integer('version').notNull(),
  snapshot: jsonb('snapshot').$type<Record<string, unknown>>().notNull(),
  contentHash: text('content_hash').notNull().default(''),
  createdBy: uuid('created_by'),
  createdAt: ts('created_at'),
});

export const ingestionRuns = pgTable('ingestion_runs', {
  id: uuid('id').primaryKey().defaultRandom(),
  actorId: uuid('actor_id'),
  packId: text('pack_id').notNull().default(''),
  dryRun: boolean('dry_run').notNull().default(false),
  status: text('status').notNull(),
  report: jsonb('report').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  createdAt: ts('created_at'),
});

export const supportTicketSequence = pgSequence('support_ticket_number_seq');

export const supportTickets = pgTable('support_tickets', {
  id: uuid('id').primaryKey().defaultRandom(),
  trackingCode: text('tracking_code').notNull().default(sql`'INSO-' || to_char(nextval('support_ticket_number_seq'), 'FM9999999999999990000')`),
  userId: uuid('user_id'),
  name: text('name').notNull(),
  email: text('email').notNull(),
  category: text('category').notNull(),
  priority: text('priority').notNull().default('normal'),
  subject: text('subject').notNull(),
  message: text('message').notNull(),
  status: text('status').notNull().default('OPEN'),
  attachmentKey: text('attachment_key'),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
}, (t) => [uniqueIndex('tickets_code_uq').on(t.trackingCode)]);

export const ticketMessages = pgTable('ticket_messages', {
  id: uuid('id').primaryKey().defaultRandom(),
  ticketId: uuid('ticket_id').notNull().references(() => supportTickets.id, { onDelete: 'cascade' }),
  authorId: uuid('author_id'),
  body: text('body').notNull(),
  internal: boolean('internal').notNull().default(false),
  createdAt: ts('created_at'),
});

export const aiConversations = pgTable('ai_conversations', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  mode: text('mode').notNull().default('socratic'),
  title: text('title').notNull().default(''),
  createdAt: ts('created_at'),
  updatedAt: ts('updated_at'),
});

export const aiMessages = pgTable('ai_messages', {
  id: uuid('id').primaryKey().defaultRandom(),
  conversationId: uuid('conversation_id').notNull().references(() => aiConversations.id, { onDelete: 'cascade' }),
  role: text('role').notNull(),
  content: text('content').notNull(),
  context: jsonb('context').$type<Record<string, unknown>>(),
  createdAt: ts('created_at'),
});

export const aiUsageLogs = pgTable('ai_usage_logs', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  conversationId: uuid('conversation_id'),
  messageId: uuid('message_id'),
  provider: text('provider').notNull().default(''),
  model: text('model').notNull().default(''),
  promptTokens: integer('prompt_tokens').notNull().default(0),
  completionTokens: integer('completion_tokens').notNull().default(0),
  costUsdMilli: integer('cost_usd_milli').notNull().default(0),
  feedback: text('feedback'),
  vision: boolean('vision').notNull().default(false),
  createdAt: ts('created_at'),
});

export const aiSettings = pgTable('ai_settings', {
  id: text('id').primaryKey().default('global'),
  systemPrompt: text('system_prompt').notNull().default(''),
  temperatureMilli: integer('temperature_milli').notNull().default(400),
  maxTokens: integer('max_tokens').notNull().default(800),
  visionEnabled: boolean('vision_enabled').notNull().default(false),
  marketingHelper: boolean('marketing_helper').notNull().default(false),
  quotas: jsonb('quotas').$type<Record<string, number>>().notNull().default(sql`'{}'::jsonb`),
  updatedAt: ts('updated_at'),
});

export const auditLogs = pgTable('audit_logs', {
  id: uuid('id').primaryKey().defaultRandom(),
  actorId: uuid('actor_id'),
  action: text('action').notNull(),
  entityType: text('entity_type').notNull(),
  entityId: text('entity_id').notNull().default(''),
  summary: jsonb('summary').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  ipHash: text('ip_hash').notNull().default(''),
  userAgent: text('user_agent').notNull().default(''),
  createdAt: ts('created_at'),
}, (t) => [index('audit_created_idx').on(t.createdAt)]);

export const siteSettings = pgTable('site_settings', {
  id: text('id').primaryKey().default('global'),
  maintenanceMode: boolean('maintenance_mode').notNull().default(false),
  registrationOpen: boolean('registration_open').notNull().default(true),
  defaultLocale: text('default_locale').notNull().default('en'),
  announcementAr: text('announcement_ar').notNull().default(''),
  announcementEn: text('announcement_en').notNull().default(''),
  announcementEnabled: boolean('announcement_enabled').notNull().default(false),
  contentVersion: integer('content_version').notNull().default(0),
  updatedAt: ts('updated_at'),
});

export const changelogEntries = pgTable('changelog_entries', {
  id: uuid('id').primaryKey().defaultRandom(),
  slug: text('slug').notNull(),
  kind: text('kind').notNull(),
  titleAr: text('title_ar').notNull().default(''),
  titleEn: text('title_en').notNull().default(''),
  bodyAr: text('body_ar').notNull().default(''),
  bodyEn: text('body_en').notNull().default(''),
  publishedAt: timestamp('published_at', { withTimezone: true }),
  createdAt: ts('created_at'),
}, (t) => [uniqueIndex('changelog_slug_uq').on(t.slug)]);

export const studyEvents = pgTable('study_events', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  kind: text('kind').notNull(),
  minutes: integer('minutes').notNull().default(0),
  meta: jsonb('meta').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  createdAt: ts('created_at'),
});
