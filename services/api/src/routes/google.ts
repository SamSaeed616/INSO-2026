import { eq } from 'drizzle-orm';
import type { FastifyInstance } from 'fastify';
import { CodeChallengeMethod, OAuth2Client } from 'google-auth-library';
import { createHash, timingSafeEqual } from 'node:crypto';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { env } from '../env.js';
import { createSession, hashPassword, readSessionToken, revokeSessionToken } from '../lib/auth.js';
import { randomToken } from '../lib/security.js';

export const googleEnabled = Boolean(env.OAUTH_GOOGLE_CLIENT_ID.trim() && env.OAUTH_GOOGLE_CLIENT_SECRET.trim());
const cookieName = 'inso_google_flow';
const cookieOptions = { httpOnly: true, secure: env.isProd, sameSite: 'lax', path: '/api/auth/google/callback', signed: true } as const;
const lifetimeSeconds = 600;
const token = z.string().regex(/^[a-zA-Z0-9_-]{43}$/);
const flow = z.object({ state: token, nonce: token, verifier: token, expires: z.number().int() });
const callback = z.object({ state: token, code: z.string().min(1).max(2048), error: z.undefined() });
const identity = z.object({
  sub: z.string().min(1).max(255), nonce: token,
  email: z.string().email().max(254).transform((email) => email.toLowerCase()),
  email_verified: z.literal(true), name: z.string().optional(), hd: z.string().min(1).optional(),
});

const equal = (a: string, b: string) => timingSafeEqual(Buffer.from(a), Buffer.from(b));

async function findOrCreateAccount(claims: z.infer<typeof identity>) {
  const users = schema.users;
  const findIdentity = async () => (await db.select().from(users).where(eq(users.googleSubject, claims.sub)))[0];
  const existing = await findIdentity();
  if (existing) return existing;
  // Never link by email. Google is only authoritative for current Gmail and Workspace addresses.
  if (!claims.email.endsWith('@gmail.com') && !claims.hd) return;
  const [settings] = await db.select().from(schema.siteSettings).where(eq(schema.siteSettings.id, 'global'));
  if (settings?.registrationOpen === false) return;
  const [created] = await db.insert(users).values({
    email: claims.email, googleSubject: claims.sub, name: claims.name?.trim().slice(0, 100) || claims.email.split('@')[0]!,
    emailVerifiedAt: new Date(), passwordHash: await hashPassword(randomToken()), locale: settings?.defaultLocale === 'ar' ? 'ar' : 'en',
  }).onConflictDoNothing().returning();
  return created ?? findIdentity();
}

export async function googleRoutes(app: FastifyInstance): Promise<void> {
  if (!googleEnabled) return;
  const redirectUri = new URL('/api/auth/google/callback', env.API_BASE_URL).href;
  const client = new OAuth2Client({ clientId: env.OAUTH_GOOGLE_CLIENT_ID.trim(), clientSecret: env.OAUTH_GOOGLE_CLIENT_SECRET.trim(), redirectUri, transporterOptions: { timeout: 8000 } });
  const failure = new URL('/login?error=oauth_failed', env.APP_BASE_URL).href;
  const success = new URL('/app', env.APP_BASE_URL).href;

  app.get('/google/start', async (_request, reply) => {
    const value = { state: randomToken(), nonce: randomToken(), verifier: randomToken(), expires: Date.now() + lifetimeSeconds * 1000 };
    const location = client.generateAuthUrl({
      scope: ['openid', 'email', 'profile'], state: value.state, nonce: value.nonce, prompt: 'select_account',
      code_challenge_method: CodeChallengeMethod.S256,
      code_challenge: createHash('sha256').update(value.verifier).digest('base64url'),
    });
    return reply.header('Referrer-Policy', 'no-referrer')
      .setCookie(cookieName, JSON.stringify(value), { ...cookieOptions, maxAge: lifetimeSeconds }).redirect(location);
  });
  app.get('/google/callback', async (request, reply) => {
    reply.header('Referrer-Policy', 'no-referrer').clearCookie(cookieName, cookieOptions);
    try {
      const signed = request.cookies[cookieName];
      if (!signed) return reply.redirect(failure);
      const unsigned = request.unsignCookie(signed);
      if (!unsigned.valid || !unsigned.value) return reply.redirect(failure);
      const saved = flow.parse(JSON.parse(unsigned.value));
      const query = callback.parse(request.query);
      if (saved.expires <= Date.now() || !equal(saved.state, query.state)) return reply.redirect(failure);
      const { tokens } = await client.getToken({ code: query.code, codeVerifier: saved.verifier });
      if (!tokens.id_token) return reply.redirect(failure);
      const verified = await client.verifyIdToken({ idToken: tokens.id_token, audience: env.OAUTH_GOOGLE_CLIENT_ID.trim() });
      const claims = identity.parse(verified.getPayload());
      if (!equal(saved.nonce, claims.nonce)) return reply.redirect(failure);
      const user = await findOrCreateAccount(claims);
      if (!user || user.suspendedAt || !user.emailVerifiedAt) return reply.redirect(failure);
      const oldToken = readSessionToken(request);
      if (oldToken) await revokeSessionToken(oldToken);
      await createSession(user.id, request, reply, 'cookie');
      return reply.redirect(success);
    } catch {
      return reply.redirect(failure);
    }
  });
}
