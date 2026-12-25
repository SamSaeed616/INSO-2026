import cookie from '@fastify/cookie';
import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import multipart from '@fastify/multipart';
import { eq, sql } from 'drizzle-orm';
import Fastify from 'fastify';
import { pathToFileURL } from 'node:url';
import { z, ZodError } from 'zod';
import { closeDb, db, schema } from './db/index.js';
import { env } from './env.js';
import { aiConfigured } from './lib/ai.js';
import { SESSION_COOKIE } from './lib/auth.js';
import { HttpError } from './lib/http.js';
import { createSlidingWindow } from './lib/security.js';
import { createStorage, storageStatus } from './lib/storage.js';
import { adminRoutes } from './routes/admin.js';
import { adminOpsRoutes } from './routes/admin-ops.js';
import { aiRoutes } from './routes/ai.js';
import { authRoutes } from './routes/auth.js';
import { googleRoutes } from './routes/google.js';
import { importRoutes } from './routes/import.js';
import { publicRoutes } from './routes/public.js';
import { studentRoutes } from './routes/student.js';
import { supportRoutes } from './routes/support.js';

export async function buildServer() {
  const app = Fastify({ logger: { level: env.NODE_ENV === 'test' ? 'silent' : 'info' }, disableRequestLogging: true, bodyLimit: 512 * 1024, requestTimeout: 30_000 });
  const origins = new Set([...env.allowedOrigins, new URL(env.APP_BASE_URL).origin]);
  const storage = createStorage();
  await app.register(helmet, { frameguard: { action: 'deny' }, referrerPolicy: { policy: 'strict-origin-when-cross-origin' }, strictTransportSecurity: env.isProd, crossOriginResourcePolicy: { policy: 'same-site' } });
  await app.register(cookie, { secret: env.SESSION_SECRET });
  await app.register(cors, { credentials: true, origin: (origin, done) => done(null, Boolean(origin && origins.has(origin))), methods: ['GET', 'HEAD', 'POST', 'PATCH', 'DELETE', 'OPTIONS'], allowedHeaders: ['Content-Type', 'Authorization'], exposedHeaders: ['Retry-After'] });
  await app.register(multipart, { limits: { fileSize: 5 * 1024 * 1024, files: 1, fields: 12, parts: 13 } });
  const limits = [
    { matches: /^\/api\/auth(?:\/|$)/, limiter: createSlidingWindow(30, 60_000) },
    { matches: /^\/api\/(?:support\/tickets|billing\/redeem|admin\/import)(?:\/|$)/, limiter: createSlidingWindow(8, 60_000) },
    { matches: /^\/api\/ai\/chat$/, limiter: createSlidingWindow(15, 60_000) },
  ];
  app.addHook('onRequest', async (request, reply) => {
    const path = request.url.split('?')[0] ?? '';
    const unsafe = !['GET', 'HEAD', 'OPTIONS'].includes(request.method);
    if (path.startsWith('/api/auth/') || path.startsWith('/api/admin/')) reply.header('Cache-Control', 'no-store');
    if (unsafe) {
      const origin = request.headers.origin;
      if ((origin && !origins.has(origin)) || (!origin && request.cookies[SESSION_COOKIE] && !request.headers.authorization)) {
        throw new HttpError(403, 'ORIGIN_FORBIDDEN');
      }
    } else if (!['/api/auth/google/start', '/api/auth/google/callback'].includes(path)) return;
    for (const rule of limits) {
      if (!rule.matches.test(path)) continue;
      const result = rule.limiter.hit(request.ip);
      if (!result.ok) {
        reply.header('Retry-After', Math.max(1, Math.ceil(result.retryAfterMs / 1000)));
        throw new HttpError(429, 'RATE_LIMITED');
      }
    }
  });
  app.setErrorHandler((error, request, reply) => {
    if (error instanceof ZodError) return reply.code(400).send({ code: 'INVALID_INPUT', issues: error.issues.map(({ path, code }) => ({ path, code })) });
    if (error instanceof HttpError) return reply.code(error.statusCode).send({ code: error.code, ...(error.details === undefined ? {} : { details: error.details }) });
    const status = error instanceof Error && 'statusCode' in error && typeof error.statusCode === 'number' ? error.statusCode : undefined;
    if (status && status >= 400 && status < 500) return reply.code(status).send({ code: 'REQUEST_REJECTED' });
    request.log.error({ errorType: error instanceof Error ? error.name : 'unknown', requestId: request.id }, 'Request failed');
    return reply.code(500).send({ code: 'INTERNAL_ERROR' });
  });
  app.get('/api/health', async (_request, reply) => {
    const start = performance.now();
    let database = false;
    let contentVersion = 0;
    try {
      await db.execute(sql`select 1`);
      const [settings] = await db.select({ version: schema.siteSettings.contentVersion }).from(schema.siteSettings).limit(1);
      contentVersion = settings?.version ?? 0;
      database = true;
    } catch { reply.code(503); }
    return reply.header('ETag', `W/"content-${contentVersion}"`).header('Cache-Control', 'no-store').send({ database, storage: storageStatus(storage), ai: { configured: aiConfigured() }, latencyMs: Math.round(performance.now() - start), contentVersion });
  });
  app.get('/api/media/:sha256', async (request, reply) => {
    const { sha256 } = z.object({ sha256: z.string().regex(/^[a-f0-9]{64}$/) }).parse(request.params);
    const { thumb } = z.object({ thumb: z.enum(['0', '1']).optional() }).parse(request.query);
    const table = schema.mediaAssets;
    const [asset] = await db.select().from(table).where(eq(table.sha256, sha256));
    if (!asset || !['image/png', 'image/jpeg', 'image/webp', 'image/svg+xml'].includes(asset.mime)) throw new HttpError(404, 'MEDIA_NOT_FOUND');
    const useThumb = thumb === '1' && !!asset.thumbKey;
    const key = useThumb && asset.thumbKey ? asset.thumbKey : asset.storageKey;
    const bytes = await storage.get(key);
    if (!bytes) throw new HttpError(404, 'MEDIA_NOT_FOUND');
    if (!useThumb && asset.mime === 'image/svg+xml') reply.header('Content-Security-Policy', "sandbox; default-src 'none'; style-src 'unsafe-inline'");
    return reply.type(useThumb ? 'image/webp' : asset.mime).header('Cache-Control', 'public, max-age=86400').send(bytes);
  });
  await app.register(publicRoutes, { prefix: '/api' });
  await app.register(studentRoutes, { prefix: '/api' });
  await app.register(supportRoutes, { prefix: '/api', storage });
  await app.register(aiRoutes, { prefix: '/api' });
  await app.register(authRoutes, { prefix: '/api/auth' });
  await app.register(googleRoutes, { prefix: '/api/auth' });
  await app.register(adminRoutes, { prefix: '/api/admin', storage });
  await app.register(adminOpsRoutes, { prefix: '/api/admin' });
  await app.register(importRoutes, { prefix: '/api/admin', storage });
  return app;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const app = await buildServer();
  for (const signal of ['SIGTERM', 'SIGINT'] as const) process.once(signal, () => {
    void app.close().then(closeDb).catch(() => { process.exitCode = 1; });
  });
  await app.listen({ host: '0.0.0.0', port: env.PORT });
}
