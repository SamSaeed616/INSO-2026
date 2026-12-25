import { mkdir, writeFile } from 'node:fs/promises';
import { zodToJsonSchema } from 'zod-to-json-schema';
import { lessonFrontmatterSchema, manifestSchema, problemSchema, syllabusSchema } from '../src/lib/content-engine/schemas.js';

const output = new URL('../../../content/_schema/', import.meta.url);
await mkdir(output, { recursive: true });
for (const [name, schema] of Object.entries({ manifest: manifestSchema, syllabus: syllabusSchema, lesson: lessonFrontmatterSchema, problem: problemSchema })) {
  await writeFile(new URL(`${name}.json`, output), `${JSON.stringify(zodToJsonSchema(schema, name), null, 2)}\n`);
}
