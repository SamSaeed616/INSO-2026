import type { FastifyRequest } from 'fastify';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { loadUser, requireRoles } from '../lib/auth.js';
import { ADMIN_ROLES, CONTENT_ROLES } from '../lib/rbac.js';

export const contentActor = async (r: FastifyRequest) => requireRoles(await loadUser(r), CONTENT_ROLES);
export const opsActor = async (r: FastifyRequest) => requireRoles(await loadUser(r), ADMIN_ROLES);
export const superActor = async (r: FastifyRequest) => requireRoles(await loadUser(r), ['SUPER_ADMIN']);
export const params = z.object({ id: z.string().uuid() });
export const pagination = z.object({ limit: z.coerce.number().int().min(1).max(100).default(50), offset: z.coerce.number().int().min(0).max(100_000).default(0) });
export type Tx = Parameters<Parameters<typeof db.transaction>[0]>[0];
export async function audit(tx: Tx, actorId: string, action: string, entityType: string, entityId: string) {
  await tx.insert(schema.auditLogs).values({ actorId, action, entityType, entityId });
}
