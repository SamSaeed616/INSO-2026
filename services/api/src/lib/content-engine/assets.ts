import { readFile } from 'node:fs/promises';
import sharp from 'sharp';
import { mimeFor, sanitizeSvg, sha256, sniffMagic } from '../security.js';

export interface ProcessedAsset {
  rel: string;
  sha256: string;
  mime: string;
  width: number | null;
  height: number | null;
  bytes: Buffer;
  thumb: Buffer | null;
}

export function findAssetRefs(text: string): string[] {
  return [...text.matchAll(/assets\/[A-Za-z0-9_./-]+/g)].map((m) => m[0]);
}

export function rewriteAssetRefs(text: string, hashes: Map<string, string>): string {
  return text.replace(/assets\/[A-Za-z0-9_./-]+/g, (rel) => {
    const sha = hashes.get(rel);
    return sha ? `/api/media/${sha}` : rel;
  });
}

const CUSTOM_TAGS = new Set(['Callout', 'Figure', 'UnitCheck', 'Spoiler']);

export function unknownCustomTags(text: string): string[] {
  const bad = new Set<string>();
  for (const match of text.matchAll(/<\/?([A-Z][A-Za-z0-9]*)\b/g)) {
    const name = match[1];
    if (name && !CUSTOM_TAGS.has(name)) bad.add(name);
  }
  return [...bad];
}

export async function processAsset(rel: string, abs: string): Promise<ProcessedAsset> {
  const raw = await readFile(abs);
  const kind = sniffMagic(raw);
  if (!kind) throw new Error('MAGIC_BYTE');
  if (kind === 'svg') {
    const clean = sanitizeSvg(raw.toString('utf8'));
    const bytes = Buffer.from(clean, 'utf8');
    let thumb: Buffer | null = null;
    let width: number | null = null;
    let height: number | null = null;
    try {
      const rendered = sharp(bytes).resize({ width: 480, height: 480, fit: 'inside' });
      const meta = await rendered.metadata();
      width = meta.width ?? null;
      height = meta.height ?? null;
      thumb = await rendered.png().toBuffer();
    } catch {
      thumb = null;
    }
    return { rel, sha256: sha256(bytes), mime: mimeFor('svg'), width, height, bytes, thumb };
  }
  const image = sharp(raw, { failOn: 'error' }).rotate();
  const main = await image.clone().resize({ width: 1600, height: 1600, fit: 'inside', withoutEnlargement: true }).webp({ quality: 82 }).toBuffer({ resolveWithObject: true });
  const thumb = await image.clone().resize({ width: 480, height: 480, fit: 'inside', withoutEnlargement: true }).webp({ quality: 72 }).toBuffer();
  return {
    rel,
    sha256: sha256(main.data),
    mime: 'image/webp',
    width: main.info.width,
    height: main.info.height,
    bytes: main.data,
    thumb,
  };
}
