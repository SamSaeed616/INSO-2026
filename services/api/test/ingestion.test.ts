import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { expect, it } from 'vitest';
import { ingestSource } from '../src/lib/content-engine/ingest.js';
import { assertMathCompatible } from '../src/lib/content-engine/mathcheck.js';
import { MemoryContentStore } from '../src/lib/content-engine/memory-store.js';
import { sanitizeSvg } from '../src/lib/security.js';

it('validates without DB writes, skips identical rows, and preserves IDs on updates', async () => {
  const root = await mkdtemp(join(tmpdir(), 'inso-ingestion-test-'));
  const store = new MemoryContentStore();
  const run = (dryRun = false) => ingestSource({ source: root, store, dryRun, publish: false });
  const writeSyllabus = (title: string) => writeFile(join(root, 'syllabus.json'), JSON.stringify([{ slug: 'topic', kind: 'topic', title: { en: title } }]));
  try {
    await writeFile(join(root, 'manifest.json'), JSON.stringify({ packId: 'test-pack', schemaVersion: 1, packVersion: '1.0.0', title: { en: 'Validation fixture' } }));
    await writeSyllabus('First title');
    expect((await run(true)).created).toHaveLength(1);
    expect(store.topics).toHaveLength(0);
    expect(store.runs).toHaveLength(0);
    expect((await run()).created).toHaveLength(1);
    expect((await run()).skipped).toHaveLength(1);
    const id = store.topics[0]?.id;
    await writeSyllabus('Second title');
    expect((await run()).updated).toHaveLength(1);
    expect(store.topics[0]?.id).toEqual(id);
    expect(store.revisions).toHaveLength(1);
    expect(store.version).toBe(2);
    expect(store.locked).toBe(false);
  } finally { await rm(root, { recursive: true, force: true }); }
});

it('rejects unsupported macros and malformed math', () => {
  expect(() => assertMathCompatible(String.raw`^{235}_{92}\text{U}`, false)).not.toThrow();
  expect(() => assertMathCompatible(String.raw`\href{https://example.test}{text}`, false)).toThrow();
  expect(() => assertMathCompatible(String.raw`\frac{1}{`, false)).toThrow();
});

it('strips executable and external SVG content while preserving geometry', () => {
  const output = sanitizeSvg('<svg xmlns="http://www.w3.org/2000/svg"><script>bad</script><circle cx="5" onclick="bad"/><use href="https://example.test/icon"/><foreignObject><g/></foreignObject></svg>');
  expect(output).toContain('<circle cx="5">');
  expect(output).not.toMatch(/script|onclick|example\.test|foreignObject/);
});
