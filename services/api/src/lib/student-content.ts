import { z } from 'zod';
import { problemPartSchema } from './content-engine/schemas.js';
import { countSigFigs, gradePart } from './grading.js';
import { HttpError } from './http.js';

export const uuid = z.string().uuid();
export const idInput = z.object({ id: uuid }).strict();
export const slug = z.string().regex(/^[a-z0-9][a-z0-9-]{0,80}$/);
export const key = z.string().regex(/^[a-z][a-z0-9]{0,7}$/);
export const page = z.object({
  limit: z.coerce.number().int().min(1).max(100).default(50),
  offset: z.coerce.number().int().min(0).max(100_000).default(0),
}).strict();

export const partAnswer = z.object({
  value: z.union([z.number(), z.string().trim().max(64).regex(/^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?$/i)
    .refine((s) => Number.isFinite(Number(s)))]).nullable().optional(),
  unit: z.string().trim().max(64).optional(),
  text: z.string().max(4000).optional(),
}).strict();
export const partAnswers = z.record(key, partAnswer).refine((answers) => Object.keys(answers).length <= 100);
export type PartAnswers = z.infer<typeof partAnswers>;

export const storedParts = z.array(problemPartSchema.extend({ maxPoints: z.number().nonnegative() })).min(1).max(100);
export type ProblemPart = z.infer<typeof storedParts>[number];

export function parseParts(value: unknown): ProblemPart[] {
  const result = storedParts.safeParse(value);
  if (!result.success || new Set(result.data.map((part) => part.key)).size !== result.data.length) {
    throw new HttpError(409, 'INVALID_PROBLEM_CONTENT');
  }
  return result.data;
}

export function publicPart(part: ProblemPart) {
  return { key: part.key, prompt: part.prompt, figures: part.figures, maxPoints: part.maxPoints, hintCount: part.hints.length };
}

export function gradeAnswers(parts: ProblemPart[], answers: PartAnswers, rubricAwards: Record<string, number> = {}) {
  const byKey = new Map(parts.map((part) => [part.key, part]));
  if ([...Object.keys(answers), ...Object.keys(rubricAwards)].some((k) => !byKey.has(k))) {
    throw new HttpError(400, 'UNKNOWN_PART');
  }
  return parts.map((part) => {
    const answer = answers[part.key];
    const value = answer?.value ?? null;
    const rubricPoints = part.rubric.reduce((total, item) => total + item.points, 0);
    const rubricAwarded = rubricAwards[part.key] ?? 0;
    if (rubricAwarded > rubricPoints) throw new HttpError(400, 'INVALID_RUBRIC_AWARD');
    const expected = part.answer ?? null;
    const grade = gradePart({ value: value == null ? null : Number(value), ...(answer?.unit == null ? {} : { unit: answer.unit }),
      rubricPoints: part.rubric.length || expected ? rubricPoints : part.maxPoints,
      rubricAwarded, key: expected, maxPoints: part.maxPoints });
    const figures = typeof value === 'string' ? countSigFigs(value) : 0;
    return { key: part.key, ...grade,
      sigFigWarning: figures && expected?.sigFigs ? figures !== expected.sigFigs : grade.sigFigWarning,
      maxPoints: part.maxPoints };
  });
}
