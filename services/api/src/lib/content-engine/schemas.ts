import { z } from 'zod';

export const localized = z.object({
  ar: z.string().optional().default(''),
  en: z.string().optional().default(''),
}).strict();

export const manifestSchema = z.object({
  packId: z.string().regex(/^[a-z0-9][a-z0-9-]{1,63}$/),
  schemaVersion: z.literal(1),
  packVersion: z.string().min(1),
  title: localized,
  description: localized.optional(),
  author: z.string().optional().default(''),
  tags: z.array(z.string()).optional().default([]),
  minAppVersion: z.string().optional().default('1.0.0'),
}).strict();

export const syllabusNodeSchema = z.object({
  slug: z.string().regex(/^[a-z0-9][a-z0-9-]{0,80}$/),
  kind: z.enum(['unit', 'topic']),
  parentSlug: z.string().nullable().optional(),
  title: localized,
  summary: localized.optional(),
  sortOrder: z.number().int().optional().default(0),
  prerequisiteSlugs: z.array(z.string()).optional().default([]),
  published: z.boolean().optional().default(false),
}).strict();

export const syllabusSchema = z.array(syllabusNodeSchema);

export const rubricItemSchema = z.object({
  key: z.string().min(1),
  points: z.number().nonnegative(),
  label: localized,
}).strict();

export const answerSchema = z.object({
  value: z.number(),
  tolerancePercent: z.number().min(0),
  unit: z.string().optional().default(''),
  sigFigs: z.number().int().positive().optional(),
}).strict();

export const problemPartSchema = z.object({
  key: z.string().regex(/^[a-z][a-z0-9]{0,7}$/),
  prompt: localized,
  hints: z.array(localized).optional().default([]),
  solution: localized.optional(),
  answer: answerSchema.optional(),
  maxPoints: z.number().positive().optional(),
  rubric: z.array(rubricItemSchema).optional().default([]),
  figures: z.array(z.string()).optional().default([]),
}).strict();

export const problemSchema = z.object({
  slug: z.string().regex(/^[a-z0-9][a-z0-9-]{0,80}$/),
  topicSlug: z.string().min(1),
  track: z.enum(['theory', 'experimental']),
  year: z.number().int().min(1990).max(2100).nullable().optional(),
  difficulty: z.number().int().min(1).max(5),
  title: localized,
  parts: z.array(problemPartSchema).min(1),
  status: z.enum(['draft', 'review', 'published', 'archived']).optional(),
}).strict();

export const lessonFrontmatterSchema = z.object({
  slug: z.string().regex(/^[a-z0-9][a-z0-9-]{0,80}$/),
  topicSlug: z.string().min(1),
  title: localized,
  summary: localized.optional(),
  locale: z.enum(['ar', 'en']).optional(),
  status: z.enum(['draft', 'review', 'published', 'archived']).optional(),
}).strict();

export type Manifest = z.infer<typeof manifestSchema>;
export type SyllabusNodeInput = z.infer<typeof syllabusNodeSchema>;
export type ProblemInput = z.infer<typeof problemSchema>;
export type LessonFrontmatter = z.infer<typeof lessonFrontmatterSchema>;
