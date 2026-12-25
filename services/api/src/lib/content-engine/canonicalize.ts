import { createHash } from 'node:crypto';

export function stableCanonicalJSON(value: unknown): string {
  return JSON.stringify(sortValue(value));
}

function sortValue(value: unknown): unknown {
  if (Array.isArray(value)) return value.map((item) => sortValue(item));
  if (value && typeof value === 'object') {
    const entries = Object.entries(value as Record<string, unknown>)
      .filter(([, inner]) => inner !== undefined)
      .sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0));
    const out: Record<string, unknown> = {};
    for (const [key, inner] of entries) out[key] = sortValue(inner);
    return out;
  }
  return value;
}

export function contentHash(value: unknown): string {
  return createHash('sha256').update(stableCanonicalJSON(value)).digest('hex');
}
