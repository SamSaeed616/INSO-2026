import { Busboy } from '@fastify/busboy';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { randomUUID } from 'node:crypto';
import { Transform } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import sharp from 'sharp';
import { z } from 'zod';
import { db, schema } from '../db/index.js';
import { HttpError } from '../lib/http.js';
import type { StorageAdapter } from '../lib/storage.js';

const categories = ['getting-started', 'virtual-lab', 'ai-assistant', 'account-security', 'billing-codes', 'technical', 'other'] as const;
const priorities = ['low', 'normal', 'high', 'urgent'] as const;
const ticketForm = z.object({
  name: z.string().trim().min(1).max(100),
  email: z.string().trim().email().max(254).transform((value) => value.toLowerCase()),
  category: z.enum(categories),
  priority: z.enum(priorities).default('normal'),
  subject: z.string().trim().min(1).max(200),
  message: z.string().trim().min(1).max(5000),
  website: z.string().trim().max(0).optional(),
}).strict();

export const MAX_SCREENSHOT_BYTES = 5 * 1024 * 1024;
const MAX_BODY_BYTES = MAX_SCREENSHOT_BYTES + 64 * 1024;
const MAX_IMAGE_PIXELS = 16_000_000;
const PNG_SIGNATURE = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
const JPEG_SIGNATURE = Buffer.from([255, 216, 255]);

export async function sanitizeScreenshot(bytes: Buffer, mime: string): Promise<Buffer> {
  if (bytes.length >= MAX_SCREENSHOT_BYTES) throw new HttpError(413, 'PAYLOAD_TOO_LARGE');
  const format = bytes.subarray(0, 8).equals(PNG_SIGNATURE) ? 'png'
    : bytes.subarray(0, 3).equals(JPEG_SIGNATURE) ? 'jpeg'
    : bytes.toString('ascii', 0, 4) === 'RIFF' && bytes.toString('ascii', 8, 12) === 'WEBP' ? 'webp' : null;
  if (!format || mime !== `image/${format}`) throw new HttpError(400, 'INVALID_ATTACHMENT');
  let clean: Buffer;
  try {
    const image = sharp(bytes, { limitInputPixels: MAX_IMAGE_PIXELS, failOn: 'warning' });
    const meta = await image.metadata();
    if (meta.format !== format || (meta.pages ?? 1) > 1) throw new Error('Unexpected image format');
    // Decode/re-encode; never persist unchecked original bytes or image metadata.
    clean = await image.rotate().toFormat(format).toBuffer();
  } catch {
    throw new HttpError(400, 'INVALID_ATTACHMENT');
  }
  if (clean.length >= MAX_SCREENSHOT_BYTES) throw new HttpError(413, 'PAYLOAD_TOO_LARGE');
  return clean;
}

async function parseTicket(request: FastifyRequest) {
  const contentType = request.headers['content-type'];
  if (!contentType || !/^multipart\/form-data(?:\s*;|$)/i.test(contentType)) throw new HttpError(415, 'MULTIPART_REQUIRED');
  const tooLarge = new HttpError(413, 'PAYLOAD_TOO_LARGE');
  if (Number(request.headers['content-length']) > MAX_BODY_BYTES) throw tooLarge;

  const fields: Record<string, string> = Object.create(null);
  let attachment: { bytes: Buffer; mime: string } | undefined;
  let issue: HttpError | undefined;
  let total = 0;
  const cap = new Transform({ transform(chunk: Buffer, _encoding, callback) {
    total += chunk.length;
    if (total > MAX_BODY_BYTES) callback(tooLarge);
    else callback(null, chunk);
  } });
  try {
    // Use strict stream completion: the shared multipart helper accepts some
    // incomplete forms. A truncated submission must never create a ticket.
    const parser = new Busboy({ headers: { 'content-type': contentType }, limits: {
      files: 1, fields: 7, parts: 8, fileSize: MAX_SCREENSHOT_BYTES, fieldSize: 20_001, headerPairs: 12, headerSize: 4096,
    } });
    for (const event of ['filesLimit', 'fieldsLimit', 'partsLimit'] as const) parser.on(event, () => { issue ??= tooLarge; });
    parser.on('field', (name, value, nameTruncated, valueTruncated) => {
      if (nameTruncated || valueTruncated) issue ??= tooLarge;
      else if (!Object.hasOwn(ticketForm.shape, name) || Object.hasOwn(fields, name)) issue ??= new HttpError(400, 'INVALID_INPUT');
      else fields[name] = value;
    });
    parser.on('file', (name, stream, _filename, _encoding, mime) => {
      const chunks: Buffer[] = [];
      stream.on('error', () => { issue ??= new HttpError(400, 'INVALID_INPUT'); });
      stream.on('limit', () => { issue ??= tooLarge; });
      if (name !== 'attachment') issue ??= new HttpError(400, 'INVALID_INPUT');
      stream.on('data', (chunk: Buffer) => { if (!issue) chunks.push(chunk); });
      stream.on('end', () => { if (!issue) attachment = { bytes: Buffer.concat(chunks), mime }; });
    });
    const abort = (error: Error) => cap.destroy(error);
    request.raw.once('error', abort);
    try {
      const completed = pipeline(cap, parser, { signal: AbortSignal.timeout(30_000) });
      request.raw.pipe(cap);
      await completed;
    } finally {
      request.raw.removeListener('error', abort);
      request.raw.unpipe(cap);
    }
  } catch (error) {
    if (error instanceof HttpError) throw error;
    throw new HttpError(400, 'INVALID_INPUT');
  }
  if (issue) throw issue;
  const { website: _honeypot, ...ticket } = ticketForm.parse(fields);
  return { ticket, attachment };
}

export async function supportRoutes(app: FastifyInstance, { storage }: { storage: StorageAdapter }): Promise<void> {
  app.post('/support/tickets', async (request, reply) => {
    reply.header('Cache-Control', 'no-store');
    const { ticket, attachment } = await parseTicket(request);
    const attachmentKey = attachment ? `private/support/${randomUUID()}` : null;
    const bytes = attachment ? await sanitizeScreenshot(attachment.bytes, attachment.mime) : null;
    let trackingCode: string;
    try {
      if (attachmentKey && attachment && bytes) await storage.put(attachmentKey, bytes, attachment.mime);
      const [created] = await db.insert(schema.supportTickets).values({ ...ticket, attachmentKey })
        .returning({ trackingCode: schema.supportTickets.trackingCode });
      if (!created) throw new Error('Ticket insert returned no tracking code');
      trackingCode = created.trackingCode;
    } catch (error) {
      if (attachmentKey) {
        try { await storage.delete(attachmentKey); }
        catch { request.log.warn('Private attachment cleanup failed'); }
      }
      throw error;
    }
    return reply.code(201).send({ trackingCode });
  });
}
