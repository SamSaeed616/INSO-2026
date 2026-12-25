import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import sharp from 'sharp';
import { afterAll, beforeAll, describe, expect, test, vi } from 'vitest';

// Point only at an empty, migrated, disposable database; never the normal app database.
const smokeUrl = process.env.PHASE5_TEST_DATABASE_URL;
const ticket = { name: 'Example Student', email: 'student@example.test', category: 'technical', priority: 'normal', subject: 'Help request', message: 'A support message.' };
const origin = 'http://localhost:8080';

function multipart(fields = ticket, file?: { bytes: Buffer; mime: string }, close = true) {
  const boundary = 'phase5-form-boundary';
  const chunks = Object.entries(fields).map(([key, value]) => Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="${key}"\r\n\r\n${value}\r\n`));
  if (file) chunks.push(Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="attachment"; filename="screenshot.png"\r\nContent-Type: ${file.mime}\r\n\r\n`), file.bytes, Buffer.from('\r\n'));
  if (close) chunks.push(Buffer.from(`--${boundary}--\r\n`));
  return { headers: { 'content-type': `multipart/form-data; boundary=${boundary}` }, payload: Buffer.concat(chunks) };
}

describe.skipIf(!smokeUrl)('Phase 5 PostgreSQL smoke', () => {
  let app: FastifyInstance;
  let storage: string;
  let resources: typeof import('../src/db/index.js');
  beforeAll(async () => {
    storage = await mkdtemp(join(tmpdir(), 'inso-phase5-'));
    vi.stubEnv('DATABASE_URL', smokeUrl);
    vi.stubEnv('APP_BASE_URL', origin);
    vi.stubEnv('API_BASE_URL', 'http://localhost:8787');
    vi.stubEnv('ALLOWED_ORIGINS', origin);
    vi.stubEnv('SESSION_SECRET', 'phase5-smoke-test-secret-at-least-32-characters');
    vi.stubEnv('STORAGE_DRIVER', 'local');
    vi.stubEnv('STORAGE_LOCAL_DIR', storage);
    vi.stubEnv('EMAIL_DRIVER', 'console');
    vi.stubEnv('OAUTH_GOOGLE_CLIENT_ID', '');
    vi.stubEnv('OAUTH_GOOGLE_CLIENT_SECRET', '');
    resources = await import('../src/db/index.js');
    app = await (await import('../src/server.js')).buildServer();
  });
  afterAll(async () => {
    await app?.close();
    await resources?.closeDb();
    if (storage) await rm(storage, { recursive: true, force: true });
    vi.unstubAllEnvs();
  });

  test('returns honest defaults and filters public metadata and counts', async () => {
    const { db, schema: t } = resources;
    const get = async (url: string) => (await app.inject(url)).json();
    for (const path of ['/api/plans', '/api/syllabus', '/api/changelog']) expect(await get(path)).toEqual([]);
    expect(await get('/api/site/config')).toEqual({ maintenanceMode: false, registrationOpen: true, defaultLocale: 'en', announcementAr: '', announcementEn: '', announcementEnabled: false, contentVersion: 0, oauthProviders: [] });
    expect((await app.inject('/api/health')).statusCode).toBe(200);
    await db.insert(t.siteSettings).values({ announcementEn: 'Visible', announcementEnabled: true, contentVersion: 7 });
    await db.insert(t.plans).values([{ slug: 'premium', sortOrder: 2 }, { slug: 'invisible', visible: false }, { slug: 'free', sortOrder: 1 }]);
    await db.insert(t.syllabusNodes).values([
      { slug: 'root', kind: 'domain', published: true },
      { slug: 'topic', kind: 'topic', parentSlug: 'root', published: true, prerequisiteSlugs: ['private'] },
      { slug: 'private', kind: 'topic', published: false },
    ]);
    await db.insert(t.lessons).values([
      { slug: 'one', topicSlug: 'topic', status: 'published' }, { slug: 'two', topicSlug: 'topic', status: 'published' },
      { slug: 'draft', topicSlug: 'topic', status: 'draft' }, { slug: 'hidden', topicSlug: 'private', status: 'published' },
    ]);
    await db.insert(t.problems).values([
      { slug: 'one', topicSlug: 'topic', status: 'published' }, { slug: 'draft', topicSlug: 'topic', status: 'draft' },
    ]);
    await db.insert(t.changelogEntries).values([
      { slug: 'feature', kind: 'FEATURE', publishedAt: new Date(1000) }, { slug: 'fix', kind: 'fix', publishedAt: new Date(2000) },
      { slug: 'draft', kind: 'feature' }, { slug: 'future', kind: 'feature', publishedAt: new Date('9999-01-01') },
    ]);
    expect(await get('/api/site/config')).toMatchObject({ announcementEn: 'Visible', contentVersion: 7 });
    expect(await get('/api/plans')).toMatchObject([{ slug: 'free' }, { slug: 'premium' }]);
    expect(await get('/api/syllabus')).toMatchObject([
      { slug: 'root', parentSlug: null, lessonCount: 0, problemCount: 0 },
      { slug: 'topic', parentSlug: 'root', prerequisiteSlugs: [], lessonCount: 2, problemCount: 1 },
    ]);
    expect(await get('/api/changelog')).toMatchObject([{ slug: 'fix', tag: 'fix' }, { slug: 'feature', tag: 'feature' }]);
    expect(await get('/api/changelog?tag=feature')).toMatchObject([{ slug: 'feature', tag: 'feature' }]);
    expect((await app.inject('/api/changelog?tag=wrong')).statusCode).toBe(400);
  });

  test('validates and rate limits multipart, generates unique codes and stores private files', async () => {
    const { db, schema: t } = resources;
    const post = (form: ReturnType<typeof multipart>, remoteAddress = '192.0.2.1') => app.inject({ method: 'POST', url: '/api/support/tickets', remoteAddress, ...form });
    const screenshot = await sharp({ create: { width: 2, height: 2, channels: 3, background: 'white' } }).png().toBuffer();
    const badRequests = [
      [multipart({ ...ticket, website: 'not empty' }), 400, 'INVALID_INPUT'],
      [multipart(ticket, { bytes: screenshot, mime: 'image/jpeg' }), 400, 'INVALID_ATTACHMENT'],
      [multipart(ticket, { bytes: Buffer.alloc(5 * 1024 * 1024), mime: 'image/png' }), 413, 'PAYLOAD_TOO_LARGE'],
      [multipart(ticket, undefined, false), 400, 'INVALID_INPUT'],
    ] as const;
    for (const [form, status, code] of badRequests) {
      const result = await post(form);
      expect(result.statusCode, result.body).toBe(status);
      expect(result.json()).toMatchObject({ code });
    }
    expect(await db.select().from(t.supportTickets)).toEqual([]);
    const responses = await Promise.all([post(multipart(ticket, { bytes: screenshot, mime: 'image/png' })), post(multipart())]);
    for (const result of responses) expect(result.statusCode, result.body).toBe(201);
    const codes = responses.map((r) => r.json().trackingCode as string);
    expect(new Set(codes).size).toBe(2);
    expect(codes.every((code) => /^INSO-\d{4,}$/.test(code))).toBe(true);
    const [withAttachment] = (await db.select().from(t.supportTickets)).filter((row) => row.attachmentKey);
    expect(withAttachment).toMatchObject({ trackingCode: codes[0], status: 'OPEN', email: ticket.email });
    expect(withAttachment?.attachmentKey).toMatch(/^private\/support\//);
    expect((await sharp(await readFile(join(storage, withAttachment!.attachmentKey!))).metadata()).format).toBe('png');
    expect((await app.inject(`/api/media/${'0'.repeat(64)}`)).statusCode).toBe(404);
    expect((await app.inject(`/api/${withAttachment!.attachmentKey}`)).statusCode).toBe(404);
    await post(multipart());
    await post(multipart());
    const limited = await post(multipart());
    expect(limited.statusCode).toBe(429);
    expect(limited.headers['retry-after']).toBeDefined();
  });

  test('registers, verifies, logs in/out, resets and revokes previous credentials', async () => {
    const account = { email: 'phase5-auth@example.test', name: 'Phase 5', password: 'ExamplePhase51' };
    const consoleSpy = vi.spyOn(console, 'info').mockImplementation(() => {});
    const post = (path: string, payload: object, cookie?: string) => app.inject({ method: 'POST', url: `/api/auth/${path}`, payload, headers: { origin, ...(cookie ? { cookie } : {}) } });
    const tokenFor = (path: string) => consoleSpy.mock.calls.flat().map(String).join('\n').match(new RegExp(`/${path}#token=([\\w-]{43})`))?.[1];
    try {
      expect((await post('register', account)).statusCode).toBe(202);
      const verify = tokenFor('verify-email');
      expect(verify).toBeDefined();
      expect((await post('login', account)).json()).toEqual({ code: 'EMAIL_VERIFICATION_REQUIRED' });
      expect((await post('verify-email', { token: verify })).statusCode).toBe(204);
      expect((await post('verify-email', { token: verify })).statusCode).toBe(400);
      const login = await post('login', account);
      expect(login.statusCode).toBe(200);
      const cookie = login.cookies.map(({ name, value }) => `${name}=${value}`).join('; ');
      const me = () => app.inject({ url: '/api/auth/me', headers: { cookie } });
      expect((await me()).json()).toMatchObject({ email: account.email, emailVerified: true });
      expect((await post('forgot-password', { email: account.email })).statusCode).toBe(202);
      const reset = tokenFor('reset-password');
      expect(reset).toBeDefined();
      const password = 'ReplacementPhase52';
      expect((await post('reset-password', { token: reset, password })).statusCode).toBe(204);
      expect((await post('reset-password', { token: reset, password })).statusCode).toBe(400);
      expect((await me()).statusCode).toBe(401);
      expect((await post('login', account)).statusCode).toBe(401);
      const next = await post('login', { ...account, password });
      expect(next.statusCode).toBe(200);
      const replacement = next.cookies.map(({ name, value }) => `${name}=${value}`).join('; ');
      expect((await post('logout', {}, replacement)).statusCode).toBe(204);
      expect((await app.inject({ url: '/api/auth/me', headers: { cookie: replacement } })).statusCode).toBe(401);
    } finally {
      consoleSpy.mockRestore();
    }
  });
});
