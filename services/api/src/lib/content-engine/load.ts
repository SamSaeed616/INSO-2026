import { readdir, readFile, stat } from 'node:fs/promises';
import path from 'node:path';
import { parse as parseYaml } from 'yaml';
import { lessonFrontmatterSchema, manifestSchema, problemSchema, syllabusSchema, type LessonFrontmatter, type Manifest, type ProblemInput, type SyllabusNodeInput } from './schemas.js';

export interface LoadedLesson {
  file: string;
  meta: LessonFrontmatter;
  body: { ar: string; en: string };
}

export interface LoadedPack {
  manifest: Manifest;
  syllabus: SyllabusNodeInput[];
  lessons: LoadedLesson[];
  problems: { file: string; data: ProblemInput }[];
  assets: { rel: string; abs: string }[];
}

export function splitFrontmatter(raw: string): { data: unknown; body: string } {
  const text = raw.replace(/^\uFEFF/, '');
  if (!text.startsWith('---')) throw new Error('FRONTMATTER_MISSING');
  const end = text.indexOf('\n---', 3);
  if (end < 0) throw new Error('FRONTMATTER_MISSING');
  const body = text.slice(end + 4).replace(/^\r?\n/, '');
  return { data: parseYaml(text.slice(3, end)), body };
}

export function splitLocales(body: string, fallback?: 'ar' | 'en'): { ar: string; en: string; implicit: boolean } {
  const buckets = { ar: [] as string[], en: [] as string[] };
  let mode: 'ar' | 'en' | null = null;
  let saw = false;
  const raw: string[] = [];
  for (const line of body.split(/\r?\n/)) {
    const open = /^:::(ar|en)\s*$/.exec(line.trim());
    if (open?.[1] === 'ar' || open?.[1] === 'en') {
      mode = open[1];
      saw = true;
      continue;
    }
    if (line.trim() === ':::' && mode) {
      mode = null;
      continue;
    }
    if (mode) buckets[mode].push(line);
    else raw.push(line);
  }
  if (!saw) {
    const text = raw.join('\n').trim();
    return {
      ar: fallback === 'ar' ? text : '',
      en: fallback === 'en' || !fallback ? text : '',
      implicit: true,
    };
  }
  return { ar: buckets.ar.join('\n').trim(), en: buckets.en.join('\n').trim(), implicit: false };
}

async function walk(dir: string): Promise<string[]> {
  const out: string[] = [];
  const entries = await readdir(dir, { withFileTypes: true });
  for (const entry of entries) {
    if (entry.name === '.gitkeep' || entry.name === '.DS_Store') continue;
    const abs = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...await walk(abs));
    else if (entry.isFile()) out.push(abs);
  }
  return out;
}

export async function loadPackDir(root: string): Promise<LoadedPack> {
  const manifestRaw = await readFile(path.join(root, 'manifest.json'), 'utf8');
  const manifest = manifestSchema.parse(JSON.parse(manifestRaw));
  let syllabus: SyllabusNodeInput[] = [];
  try {
    const raw = await readFile(path.join(root, 'syllabus.json'), 'utf8');
    syllabus = syllabusSchema.parse(JSON.parse(raw));
  } catch (error) {
    const missing = error instanceof Error && 'code' in error && (error as NodeJS.ErrnoException).code === 'ENOENT';
    if (!missing) throw error;
  }
  const lessonsDir = path.join(root, 'lessons');
  const problemsDir = path.join(root, 'problems');
  const assetsDir = path.join(root, 'assets');
  const lessons: LoadedLesson[] = [];
  if (await exists(lessonsDir)) {
    for (const abs of await walk(lessonsDir)) {
      if (!abs.endsWith('.md')) continue;
      const parsed = splitFrontmatter(await readFile(abs, 'utf8'));
      const meta = lessonFrontmatterSchema.parse(parsed.data);
      const body = splitLocales(parsed.body, meta.locale);
      lessons.push({ file: path.relative(root, abs), meta, body: { ar: body.ar, en: body.en } });
    }
  }
  const problems: LoadedPack['problems'] = [];
  if (await exists(problemsDir)) {
    for (const abs of await walk(problemsDir)) {
      if (!abs.endsWith('.json')) continue;
      problems.push({ file: path.relative(root, abs), data: problemSchema.parse(JSON.parse(await readFile(abs, 'utf8'))) });
    }
  }
  const assets: LoadedPack['assets'] = [];
  if (await exists(assetsDir)) {
    for (const abs of await walk(assetsDir)) {
      const rel = `assets/${path.relative(assetsDir, abs).split(path.sep).join('/')}`;
      assets.push({ rel, abs });
    }
  }
  return { manifest, syllabus, lessons, problems, assets };
}

async function exists(target: string): Promise<boolean> {
  try {
    const info = await stat(target);
    return info.isDirectory();
  } catch {
    return false;
  }
}
