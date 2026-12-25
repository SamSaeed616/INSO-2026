import { PassThrough } from 'node:stream';
import type { FastifyInstance } from 'fastify';
import { and, asc, count, desc, eq, gte, sql } from 'drizzle-orm';
import sharp from 'sharp';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { env } from '../env.js';
import { aiConfigured, buildSystemPrompt, chatModel, estimateCostMilli, streamChat, wrapUntrustedContext } from '../lib/ai.js';
import type { AiImage, ChatTurn } from '../lib/ai.js';
import { loadUser, requireUser } from '../lib/auth.js';
import type { AuthUser } from '../lib/auth.js';
import { HttpError } from '../lib/http.js';
import { sniffMagic } from '../lib/security.js';

const { aiConversations: conversations, aiMessages: messages, aiUsageLogs: usage, aiSettings: settings, plans, users } = schema;
const idParam = z.object({ id: z.string().uuid() });
const imageLimit = 350_000;
const chatBody = z.object({
  message: z.string().trim().min(1).max(4000),
  conversationId: z.string().uuid().optional(),
  context: z.object({
    route: z.string().max(256).default('/'), locale: z.enum(['ar', 'en']).default('en'),
    roleMode: z.string().max(30).optional(), pageTitle: z.string().max(200).optional(),
    selectedText: z.string().max(2000).optional(), entityType: z.string().max(40).optional(),
    entityId: z.string().max(160).optional(),
    visibleState: z.record(z.string().max(64), z.union([z.string().max(500), z.number(), z.boolean()]))
      .refine((state) => Object.keys(state).length <= 16).optional(),
  }).optional(),
  image: z.object({ mime: z.enum(['image/jpeg', 'image/png']), data: z.string().max(Math.ceil(imageLimit / 3) * 4).regex(/^[A-Za-z0-9+/]+={0,2}$/) }).optional(),
  visionConsent: z.literal(true).optional(),
});

export function ownedConversation(userId: string, id?: string) {
  return and(eq(conversations.userId, userId), id ? eq(conversations.id, id) : undefined);
}

async function getConversation(userId: string, id: string) {
  const [row] = await db.select().from(conversations).where(ownedConversation(userId, id));
  if (!row) throw new HttpError(404, 'CONVERSATION_NOT_FOUND');
  return row;
}

function utcStart() {
  const start = new Date();
  start.setUTCHours(0, 0, 0, 0);
  return start;
}

function today(userId: string) {
  return and(eq(usage.userId, userId), gte(usage.createdAt, utcStart()));
}

async function capabilities(user: AuthUser) {
  const [config] = await db.select().from(settings).where(eq(settings.id, 'global'));
  const active = user.planId && (!user.planExpiresAt || Date.parse(user.planExpiresAt) > Date.now());
  const [plan] = await db.select({ quotas: plans.quotas }).from(plans)
    .where(active && user.planId ? eq(plans.id, user.planId) : eq(plans.slug, 'free'));
  const configuredLimit = plan?.quotas.aiMessagesPerDay ?? config?.quotas.aiMessagesPerDay ?? 5;
  const limit = typeof configuredLimit === 'number' && Number.isFinite(configuredLimit) ? Math.max(0, Math.floor(configuredLimit)) : 5;
  return {
    limit, visionEnabled: config?.visionEnabled !== false && plan?.quotas.aiVisionEnabled === true,
    system: buildSystemPrompt(config?.systemPrompt),
    temperature: Math.min(1, Math.max(0, (config?.temperatureMilli ?? 400) / 1000)),
    maxTokens: Math.min(4096, Math.max(1, config?.maxTokens ?? 800)),
  };
}

async function cleanImage(image: AiImage): Promise<AiImage> {
  const bytes = Buffer.from(image.data, 'base64');
  if (bytes.length > imageLimit || bytes.toString('base64') !== image.data || sniffMagic(bytes) !== (image.mime === 'image/png' ? 'png' : 'jpeg')) {
    throw new HttpError(400, 'INVALID_IMAGE');
  }
  try {
    const cleaned = await sharp(bytes, { limitInputPixels: 4_000_000 }).rotate()
      .resize({ width: 1024, height: 1536, fit: 'inside', withoutEnlargement: true })
      .flatten({ background: '#ffffff' }).jpeg({ quality: 75 }).toBuffer();
    if (cleaned.length > imageLimit) throw new Error('IMAGE_TOO_LARGE');
    return { mime: 'image/jpeg', data: cleaned.toString('base64') };
  } catch { throw new HttpError(400, 'INVALID_IMAGE'); }
}

async function reserve(userId: string, body: z.infer<typeof chatBody>, limit: number, wrapped: string, vision: boolean) {
  return db.transaction(async (tx) => {
    // Serialize daily quota reservations per account, including across API processes.
    await tx.select({ id: users.id }).from(users).where(eq(users.id, userId)).for('update');
    const [{ used } = { used: 0 }] = await tx.select({ used: count() }).from(usage).where(today(userId));
    if (used >= limit) throw new HttpError(429, 'AI_DAILY_QUOTA');
    let id = body.conversationId;
    if (id) {
      const [row] = await tx.update(conversations).set({ updatedAt: new Date() }).where(ownedConversation(userId, id)).returning({ id: conversations.id });
      if (!row) throw new HttpError(404, 'CONVERSATION_NOT_FOUND');
    } else {
      const [row] = await tx.insert(conversations).values({ userId, title: body.message.slice(0, 80) }).returning({ id: conversations.id });
      if (!row) throw new Error('AI_CONVERSATION_INSERT_FAILED');
      id = row.id;
    }
    const history = await tx.select({ role: messages.role, content: messages.content }).from(messages)
      .where(eq(messages.conversationId, id)).orderBy(desc(messages.createdAt), desc(messages.id)).limit(12);
    await tx.insert(messages).values({ conversationId: id, role: 'user', content: body.message, context: { screenContext: wrapped } });
    const [log] = await tx.insert(usage).values({ userId, conversationId: id, provider: env.AI_PROVIDER, model: chatModel(vision), vision }).returning({ id: usage.id });
    if (!log) throw new Error('AI_USAGE_INSERT_FAILED');
    return { id, history: history.reverse(), logId: log.id, remaining: limit - used - 1 };
  });
}

export async function aiRoutes(app: FastifyInstance): Promise<void> {
  app.addHook('onRequest', async (_request, reply) => { reply.header('Cache-Control', 'no-store'); });

  app.get('/ai/conversations', async (request) => {
    const user = requireUser(await loadUser(request));
    const config = await capabilities(user);
    const [{ used } = { used: 0 }] = await db.select({ used: count() }).from(usage).where(today(user.id));
    const rows = await db.select().from(conversations).where(ownedConversation(user.id)).orderBy(desc(conversations.updatedAt)).limit(100);
    return { conversations: rows, remaining: Math.max(config.limit - used, 0), visionEnabled: config.visionEnabled && aiConfigured(), configured: aiConfigured() };
  });

  app.get('/ai/conversations/:id', async (request) => {
    const user = requireUser(await loadUser(request));
    const { id } = idParam.parse(request.params);
    const conversation = await getConversation(user.id, id);
    const rows = await db.select({ id: messages.id, role: messages.role, content: messages.content, feedback: usage.feedback })
      .from(messages).leftJoin(usage, and(eq(usage.messageId, messages.id), eq(usage.userId, user.id)))
      .where(eq(messages.conversationId, id)).orderBy(desc(messages.createdAt), desc(messages.id)).limit(120);
    return { conversation, messages: rows.reverse() };
  });

  app.delete('/ai/conversations/:id', async (request, reply) => {
    const user = requireUser(await loadUser(request));
    const { id } = idParam.parse(request.params);
    const [result] = await db.delete(conversations).where(ownedConversation(user.id, id)).returning({ id: conversations.id });
    if (!result) throw new HttpError(404, 'CONVERSATION_NOT_FOUND');
    return reply.code(204).send();
  });

  app.post('/ai/messages/:id/feedback', async (request, reply) => {
    const user = requireUser(await loadUser(request));
    const { id } = idParam.parse(request.params);
    const { feedback } = z.object({ feedback: z.enum(['up', 'down']) }).parse(request.body);
    const owned = db.select({ id: messages.id }).from(messages).innerJoin(conversations, eq(messages.conversationId, conversations.id))
      .where(and(ownedConversation(user.id), eq(messages.id, id), eq(messages.role, 'assistant')));
    const [row] = await db.update(usage).set({ feedback }).where(and(eq(usage.userId, user.id), eq(usage.messageId, id), sql`exists (${owned})`)).returning({ id: usage.id });
    if (!row) throw new HttpError(404, 'MESSAGE_NOT_FOUND');
    return reply.code(204).send();
  });

  app.post('/ai/chat', async (request, reply) => {
    const user = requireUser(await loadUser(request));
    const body = chatBody.parse(request.body);
    const headers = reply.type('text/event-stream; charset=utf-8').header('Cache-Control', 'no-cache, no-store')
      .header('X-Accel-Buffering', 'no').header('Vary', 'Origin');
    // Use Fastify's normal streaming response so CORS and security hooks remain active.
    if (!aiConfigured()) return headers.send('event: notice\ndata: {"code":"AI_NOT_CONFIGURED","message":"AI is not configured yet."}\n\n');
    const config = await capabilities(user);
    const restricted = /(?:^|\/)(?:problems|exam)(?:\/|$)/.test(body.context?.route ?? '') || /^(problem|exam)$/.test(body.context?.entityType ?? '');
    if (body.image && (!body.visionConsent || !config.visionEnabled || restricted)) throw new HttpError(403, 'AI_VISION_FORBIDDEN');
    const image = body.image ? await cleanImage(body.image) : undefined;
    const context = body.context;
    const wrapped = wrapUntrustedContext(restricted && context ? {
      route: context.route, locale: context.locale, entityType: context.entityType, entityId: context.entityId,
    } : context);
    const reserved = await reserve(user.id, body, config.limit, wrapped, !!image);
    const turns: ChatTurn[] = [
      { role: 'system', content: config.system },
      ...reserved.history.flatMap((turn): ChatTurn[] => turn.role === 'user' || turn.role === 'assistant' ? [{ role: turn.role, content: turn.content }] : []),
      { role: 'user', content: `${wrapped}\n\nLearner message:\n${body.message}` },
    ];
    const abort = new AbortController();
    const closed = () => abort.abort();
    reply.raw.once('close', closed);
    const signal = AbortSignal.any([abort.signal, AbortSignal.timeout(90_000)]);
    const channel = new PassThrough();
    channel.once('close', closed);
    const event = (name: string, data: unknown) => { if (!channel.destroyed) channel.write(`event: ${name}\ndata: ${JSON.stringify(data)}\n\n`); };
    void (async () => {
      let content = '', promptTokens = 0, completionTokens = 0;
      let messageId: string | undefined;
      const heartbeat = setInterval(() => { if (!channel.destroyed) channel.write(': heartbeat\n\n'); }, 12_000);
      try {
        event('meta', { conversationId: reserved.id, remaining: reserved.remaining });
        for await (const delta of streamChat(turns, { ...config, image, signal })) {
          if (delta.notice) event('notice', { code: delta.notice });
          promptTokens = delta.promptTokens ?? promptTokens;
          completionTokens = delta.completionTokens ?? completionTokens;
          if (delta.text) {
            content += delta.text;
            if (content.length > 40_000) throw new Error('AI_RESPONSE_TOO_LARGE');
            event('delta', { text: delta.text });
          }
        }
        if (!content.trim()) throw new Error('AI_EMPTY_RESPONSE');
        const [saved] = await db.insert(messages).values({ conversationId: reserved.id, role: 'assistant', content }).returning({ id: messages.id });
        messageId = saved?.id;
      } catch {
        if (!abort.signal.aborted) event('error', { code: 'AI_UNAVAILABLE' });
      } finally {
        clearInterval(heartbeat);
        await db.update(usage).set({ messageId, promptTokens, completionTokens, costUsdMilli: estimateCostMilli(promptTokens, completionTokens, chatModel(!!image)) })
          .where(eq(usage.id, reserved.logId)).catch(() => request.log.warn('AI usage update failed'));
        if (messageId) event('done', { messageId });
        reply.raw.off('close', closed);
        channel.end();
      }
    })();
    return headers.send(channel);
  });
}
