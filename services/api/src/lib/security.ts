import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import path from 'node:path';
import { SaxesParser } from 'saxes';

export function sha256(value: string | Buffer): string {
  return createHash('sha256').update(value).digest('hex');
}

export function randomToken(bytes = 32): string {
  return randomBytes(bytes).toString('base64url');
}

export function hashIp(ip: string, secret: string): string {
  return sha256(`${secret}|${ip}`).slice(0, 32);
}

export function safeEqual(a: string, b: string): boolean {
  const left = Buffer.from(a);
  const right = Buffer.from(b);
  if (left.length !== right.length) return false;
  return timingSafeEqual(left, right);
}

export interface RateHit {
  ok: boolean;
  remaining: number;
  retryAfterMs: number;
}

export function createSlidingWindow(limit: number, windowMs: number) {
  const buckets = new Map<string, number[]>();
  let nextSweep = 0;
  return {
    hit(key: string, now = Date.now()): RateHit {
      const start = now - windowMs;
      if (now >= nextSweep) {
        for (const [bucket, hits] of buckets) if ((hits.at(-1) ?? 0) <= start) buckets.delete(bucket);
        nextSweep = now + windowMs;
      }
      if (!buckets.has(key) && buckets.size >= 25_000) return { ok: false, remaining: 0, retryAfterMs: windowMs };
      const arr = (buckets.get(key) ?? []).filter((t) => t > start);
      if (arr.length >= limit) {
        buckets.set(key, arr);
        return { ok: false, remaining: 0, retryAfterMs: Math.max(0, (arr[0] ?? now) + windowMs - now) };
      }
      arr.push(now);
      buckets.set(key, arr);
      return { ok: true, remaining: limit - arr.length, retryAfterMs: 0 };
    },
    reset(): void {
      buckets.clear();
      nextSweep = 0;
    },
  };
}

export type MagicKind = 'png' | 'jpeg' | 'webp' | 'svg';

export function sniffMagic(buf: Buffer): MagicKind | null {
  if (buf.length >= 8 && buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4e && buf[3] === 0x47) return 'png';
  if (buf.length >= 3 && buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) return 'jpeg';
  if (buf.length >= 12 && buf.toString('ascii', 0, 4) === 'RIFF' && buf.toString('ascii', 8, 12) === 'WEBP') return 'webp';
  const head = buf.subarray(0, Math.min(buf.length, 512)).toString('utf8').trimStart().toLowerCase();
  if (head.startsWith('<svg') || head.startsWith('<?xml')) return 'svg';
  return null;
}

export function mimeFor(kind: MagicKind): string {
  if (kind === 'png') return 'image/png';
  if (kind === 'jpeg') return 'image/jpeg';
  if (kind === 'webp') return 'image/webp';
  return 'image/svg+xml';
}

const svgElements = new Set('svg g defs title desc path rect circle ellipse line polyline polygon text tspan linearGradient radialGradient stop clipPath mask use symbol'.split(' '));
const svgAttributes = new Set('id viewBox x y x1 y1 x2 y2 cx cy r rx ry fx fy width height d points transform preserveAspectRatio fill fill-rule fill-opacity stroke stroke-width stroke-opacity stroke-linecap stroke-linejoin stroke-dasharray opacity clip-path mask offset stop-color stop-opacity gradientTransform gradientUnits text-anchor dominant-baseline font-size font-family font-weight dx dy href xlink:href'.split(' '));
const xmlEscape = (value: string) => value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
const svgNamespace = 'http://www.w3.org/2000/svg';
const xlinkNamespace = 'http://www.w3.org/1999/xlink';
const fragment = /^#[A-Za-z_][\w:.-]*$/;

/** Serialize only inert SVG elements and permitted presentation attributes. */
export function sanitizeSvg(input: string): string {
  const parser = new SaxesParser({ xmlns: true });
  const output: string[] = [];
  const kept: boolean[] = [];
  parser.on('doctype', () => { throw new Error('SVG_DOCTYPE'); });
  parser.on('error', () => { throw new Error('SVG_INVALID_XML'); });
  parser.on('opentag', (tag) => {
    const safeNamespace = tag.uri === svgNamespace || !tag.uri && !tag.prefix;
    const root = kept.length === 0;
    if (root && (tag.local !== 'svg' || !safeNamespace)) throw new Error('SVG_ROOT_MISSING');
    const keep = (root || kept.at(-1) === true) && safeNamespace && svgElements.has(tag.local);
    kept.push(keep);
    if (!keep) return;
    const attrs: string[] = root ? [`xmlns="${svgNamespace}"`, `xmlns:xlink="${xlinkNamespace}"`] : [];
    for (const attr of Object.values(tag.attributes)) {
      if (!(attr.uri === '' || attr.uri === xlinkNamespace && attr.local === 'href')) continue;
      const name = attr.uri === xlinkNamespace ? 'xlink:href' : attr.local;
      if (!svgAttributes.has(name)) continue;
      const value = attr.value.trim();
      if (attr.local === 'href' && !fragment.test(value)) continue;
      if (['fill', 'stroke', 'clip-path', 'mask'].includes(name) && !/^(?:none|currentColor|transparent|[a-zA-Z]+|#[0-9a-fA-F]{3,8}|(?:rgba?|hsla?)\([0-9.,% +\-/]+\)|url\(#[A-Za-z_][\w:.-]*\))$/.test(value)) continue;
      attrs.push(`${name}="${xmlEscape(value)}"`);
    }
    output.push(`<${tag.local}${attrs.length ? ` ${attrs.join(' ')}` : ''}>`);
  });
  parser.on('closetag', (tag) => { if (kept.pop()) output.push(`</${tag.local}>`); });
  parser.on('text', (text) => { if (kept.at(-1)) output.push(xmlEscape(text)); });
  parser.on('cdata', (text) => { if (kept.at(-1)) output.push(xmlEscape(text)); });
  parser.write(input).close();
  if (!output.length) throw new Error('SVG_ROOT_MISSING');
  return output.join('');
}

export function assertInside(root: string, target: string): string {
  const base = path.resolve(root);
  const resolved = path.resolve(base, target);
  if (resolved !== base && !resolved.startsWith(base + path.sep)) {
    throw new Error('PATH_ESCAPE');
  }
  return resolved;
}

const ZIP_SIG = 0x06054b50;

export interface ZipEntryPlan {
  name: string;
  compressedSize: number;
  uncompressedSize: number;
  method: number;
  localHeaderOffset: number;
  symlink: boolean;
}

/** Read the ZIP central directory without inflating entries. */
export function readZipCentralDirectory(buf: Buffer): ZipEntryPlan[] {
  let eocd = -1;
  const min = Math.max(0, buf.length - 22 - 65535);
  for (let i = buf.length - 22; i >= min; i--) {
    if (buf.readUInt32LE(i) === ZIP_SIG) {
      eocd = i;
      break;
    }
  }
  if (eocd < 0) throw new Error('ZIP_EOCD_MISSING');
  const count = buf.readUInt16LE(eocd + 10);
  const cdOffset = buf.readUInt32LE(eocd + 16);
  const entries: ZipEntryPlan[] = [];
  let cursor = cdOffset;
  for (let n = 0; n < count; n++) {
    if (buf.readUInt32LE(cursor) !== 0x02014b50) throw new Error('ZIP_CD_CORRUPT');
    const method = buf.readUInt16LE(cursor + 10);
    const compressedSize = buf.readUInt32LE(cursor + 20);
    const uncompressedSize = buf.readUInt32LE(cursor + 24);
    const nameLen = buf.readUInt16LE(cursor + 28);
    const extraLen = buf.readUInt16LE(cursor + 30);
    const commentLen = buf.readUInt16LE(cursor + 32);
    const external = buf.readUInt32LE(cursor + 38);
    const localHeaderOffset = buf.readUInt32LE(cursor + 42);
    const name = buf.subarray(cursor + 46, cursor + 46 + nameLen).toString('utf8');
    const mode = (external >> 16) & 0xffff;
    const symlink = (mode & 0o170000) === 0o120000;
    entries.push({ name, compressedSize, uncompressedSize, method, localHeaderOffset, symlink });
    cursor += 46 + nameLen + extraLen + commentLen;
  }
  return entries;
}

export const ZIP_LIMITS = {
  maxEntries: 500,
  maxUncompressed: 50 * 1024 * 1024,
  maxRatio: 25,
};

export function assertZipSafe(entries: ZipEntryPlan[]): void {
  if (entries.length > ZIP_LIMITS.maxEntries) throw new Error('ZIP_TOO_MANY_ENTRIES');
  let total = 0;
  for (const entry of entries) {
    if (entry.symlink) throw new Error('ZIP_SYMLINK');
    const name = entry.name.replace(/\\/g, '/');
    if (name.startsWith('/') || name.split('/').includes('..')) throw new Error('ZIP_SLIP');
    total += entry.uncompressedSize;
    if (total > ZIP_LIMITS.maxUncompressed) throw new Error('ZIP_TOO_LARGE');
    const compressed = Math.max(entry.compressedSize, 1);
    if (entry.uncompressedSize / compressed > ZIP_LIMITS.maxRatio) throw new Error('ZIP_BOMB');
  }
}
