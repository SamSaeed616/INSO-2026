import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { extname, join } from 'node:path';
import { desc } from 'drizzle-orm';
import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { loadUser, requireRoles } from '../lib/auth.js';
import { ingestSource } from '../lib/content-engine/ingest.js';
import { withPostgresContentStore } from '../lib/content-engine/postgres-store.js';
import { HttpError } from '../lib/http.js';
import { ADMIN_ROLES, CONTENT_ROLES } from '../lib/rbac.js';
import type { StorageAdapter } from '../lib/storage.js';

export async function importRoutes(app: FastifyInstance, { storage }: { storage: StorageAdapter }) {
  app.post('/import', async (request, reply) => {
    const { dryRun, publish } = z.object({ dryRun: z.enum(['true', 'false']).default('true'), publish: z.enum(['true', 'false']).default('false') }).parse(request.query);
    const actor = requireRoles(await loadUser(request), publish === 'true' ? ADMIN_ROLES : CONTENT_ROLES);
    const file = await request.file({ limits: { fileSize: 50 * 1024 * 1024, files: 1, fields: 0, parts: 2 } });
    if (!file) throw new HttpError(400, 'PACK_REQUIRED');
    const extension = extname(file.filename).toLowerCase();
    if (!['.zip', '.json', '.md'].includes(extension) || (extension !== '.zip' && dryRun === 'false')) throw new HttpError(400, 'UNSUPPORTED_PACK');
    const bytes = await file.toBuffer();
    const directory = await mkdtemp(join(tmpdir(), 'inso-import-'));
    const source = join(directory, `upload${extension}`);
    try {
      await writeFile(source, bytes, { flag: 'wx' });
      const report = await withPostgresContentStore(storage, (store) => ingestSource({ source, store, dryRun: dryRun === 'true', publish: publish === 'true', actorId: actor.id }));
      return reply.code(report.status === 'failed' ? 422 : 200).send(report);
    } catch (error) {
      if (error instanceof Error && error.message === 'INGEST_LOCKED') throw new HttpError(409, 'INGEST_LOCKED');
      if (error instanceof Error && /^ZIP_[A-Z_]+$/.test(error.message)) throw new HttpError(422, error.message);
      throw error;
    } finally {
      await rm(directory, { recursive: true, force: true });
    }
  });
  app.get('/import/runs', async (request) => {
    requireRoles(await loadUser(request), CONTENT_ROLES);
    return db.select().from(schema.ingestionRuns).orderBy(desc(schema.ingestionRuns.createdAt)).limit(50);
  });
}
