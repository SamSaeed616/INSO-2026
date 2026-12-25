import { DeleteObjectCommand, GetObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { env } from '../env.js';
import { assertInside } from './security.js';

export interface StorageAdapter {
  kind: 'local' | 's3';
  put(key: string, data: Buffer, mime: string): Promise<void>;
  get(key: string): Promise<Buffer | null>;
  delete(key: string): Promise<void>;
}

function cleanKey(key: string): string {
  const norm = key.replace(/\\/g, '/').replace(/^\/+/, '');
  if (!norm || norm.includes('..')) throw new Error('STORAGE_KEY');
  return norm;
}

export class LocalDiskStorage implements StorageAdapter {
  kind = 'local' as const;
  constructor(private root: string) {}

  async put(key: string, data: Buffer): Promise<void> {
    const dest = assertInside(this.root, cleanKey(key));
    await mkdir(path.dirname(dest), { recursive: true });
    await writeFile(dest, data);
  }

  async get(key: string): Promise<Buffer | null> {
    try {
      return await readFile(assertInside(this.root, cleanKey(key)));
    } catch {
      return null;
    }
  }

  async delete(key: string): Promise<void> {
    await rm(assertInside(this.root, cleanKey(key)), { force: true });
  }
}

export class S3Storage implements StorageAdapter {
  kind = 's3' as const;
  private client: S3Client;
  constructor(
    private bucket: string,
    endpoint: string,
    region: string,
    accessKey: string,
    secretKey: string,
  ) {
    this.client = new S3Client({
      region: region || 'auto',
      endpoint: endpoint || undefined,
      forcePathStyle: Boolean(endpoint),
      credentials: { accessKeyId: accessKey, secretAccessKey: secretKey },
    });
  }

  async put(key: string, data: Buffer, mime: string): Promise<void> {
    await this.client.send(new PutObjectCommand({
      Bucket: this.bucket,
      Key: cleanKey(key),
      Body: data,
      ContentType: mime,
    }));
  }

  async get(key: string): Promise<Buffer | null> {
    try {
      const out = await this.client.send(new GetObjectCommand({ Bucket: this.bucket, Key: cleanKey(key) }));
      const bytes = await out.Body?.transformToByteArray();
      return bytes ? Buffer.from(bytes) : null;
    } catch {
      return null;
    }
  }

  async delete(key: string): Promise<void> {
    await this.client.send(new DeleteObjectCommand({ Bucket: this.bucket, Key: cleanKey(key) }));
  }
}

export function createStorage(): StorageAdapter {
  if (env.STORAGE_DRIVER === 's3') {
    if (!env.S3_BUCKET || !env.S3_ACCESS_KEY || !env.S3_SECRET_KEY) {
      throw new Error('STORAGE_DRIVER=s3 requires S3_BUCKET, S3_ACCESS_KEY, and S3_SECRET_KEY');
    }
    return new S3Storage(env.S3_BUCKET, env.S3_ENDPOINT, env.S3_REGION, env.S3_ACCESS_KEY, env.S3_SECRET_KEY);
  }
  const root = path.resolve(process.cwd(), '../../storage/uploads');
  return new LocalDiskStorage(root);
}

export function storageStatus(storage: StorageAdapter): { driver: string; configured: boolean } {
  return { driver: storage.kind, configured: true };
}
