import { readdir } from 'node:fs/promises';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { closeDb } from '../src/db/index.js';
import { ingestSource } from '../src/lib/content-engine/ingest.js';
import { withPostgresContentStore } from '../src/lib/content-engine/postgres-store.js';
import { createStorage } from '../src/lib/storage.js';

export async function runContent(dryRun: boolean, args: string[]): Promise<void> {
  try {
    const paths = args.filter((arg) => !arg.startsWith('--'));
    if (paths.length > 1 || args.some((arg) => arg.startsWith('--') && !['--dry-run', '--publish', '--status=draft'].includes(arg))) throw new Error('Usage: [path] [--dry-run] [--publish | --status=draft]');
    const root = fileURLToPath(new URL('../../../content/packages/', import.meta.url));
    const sources = paths[0] ? [resolve(process.env.INIT_CWD ?? process.cwd(), paths[0])] : (await readdir(root, { withFileTypes: true })).filter((entry) => entry.isDirectory() || entry.isFile() && entry.name.endsWith('.zip')).map((entry) => resolve(root, entry.name)).sort();
    if (!sources.length) console.info('No content packs found.');
    const storage = createStorage();
    for (const source of sources) {
      const report = await withPostgresContentStore(storage, (store) => ingestSource({ source, store, dryRun: dryRun || args.includes('--dry-run'), publish: args.includes('--publish') }));
      console.info(JSON.stringify(report, null, 2));
      if (report.status === 'failed') process.exitCode = 1;
    }
  } finally { await closeDb(); }
}
