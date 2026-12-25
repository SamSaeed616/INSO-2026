import { mkdir, writeFile } from 'node:fs/promises';
import { manifestSchema } from '../src/lib/content-engine/schemas.js';

const slug = process.argv[2];
const manifest = manifestSchema.parse({ packId: slug, schemaVersion: 1, packVersion: '1.0.0', title: { en: slug } });
const directory = new URL(`../../../content/packages/${manifest.packId}/`, import.meta.url);
await mkdir(directory);
await writeFile(new URL('manifest.json', directory), `${JSON.stringify(manifest, null, 2)}\n`, { flag: 'wx' });
for (const folder of ['lessons', 'problems', 'assets']) await mkdir(new URL(`${folder}/`, directory));
console.info(`Created content/packages/${manifest.packId}`);
