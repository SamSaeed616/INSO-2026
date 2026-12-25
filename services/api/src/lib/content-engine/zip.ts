import { createWriteStream } from 'node:fs';
import { mkdir } from 'node:fs/promises';
import path from 'node:path';
import yauzl from 'yauzl';
import { assertInside, assertZipSafe, readZipCentralDirectory } from '../security.js';

function openBuffer(buffer: Buffer): Promise<yauzl.ZipFile> {
  return new Promise((resolve, reject) => {
    yauzl.fromBuffer(buffer, { lazyEntries: true, validateEntrySizes: true }, (error, zip) => {
      if (error || !zip) reject(error ?? new Error('ZIP_OPEN'));
      else resolve(zip);
    });
  });
}

function ignored(name: string): boolean {
  const norm = name.replace(/\\/g, '/');
  return norm.startsWith('__MACOSX/') || norm.endsWith('.DS_Store') || norm.split('/').includes('.DS_Store');
}

export async function unpackZip(buf: Buffer, dest: string): Promise<void> {
  const plan = readZipCentralDirectory(buf).filter((entry) => !ignored(entry.name));
  assertZipSafe(plan);
  await mkdir(dest, { recursive: true });
  const zip = await openBuffer(buf);
  if (!zip) throw new Error('ZIP_OPEN');
  await new Promise<void>((resolve, reject) => {
    zip.on('error', reject);
    zip.on('end', () => resolve());
    zip.on('entry', (entry) => {
      const name = entry.fileName.replace(/\\/g, '/');
      if (ignored(name)) {
        zip.readEntry();
        return;
      }
      let target: string;
      try {
        target = assertInside(dest, name);
      } catch (error) {
        reject(error);
        return;
      }
      if (/\/$/.test(name)) {
        mkdir(target, { recursive: true }).then(() => zip.readEntry(), reject);
        return;
      }
      zip.openReadStream(entry, (err, stream) => {
        if (err || !stream) {
          reject(err ?? new Error('ZIP_STREAM'));
          return;
        }
        mkdir(path.dirname(target), { recursive: true }).then(() => {
          const out = createWriteStream(target);
          stream.pipe(out);
          out.on('finish', () => zip.readEntry());
          out.on('error', reject);
          stream.on('error', reject);
        }, reject);
      });
    });
    zip.readEntry();
  });
}
