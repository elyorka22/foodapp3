import { Controller, Get, Query, Res } from '@nestjs/common';
import { Response } from 'express';
import { imageWidthBucket, shrinkImage } from '../../common/utils/shrink-image';
import { StorageService } from '../storage/storage.service';

const cache = new Map<string, Buffer>();
let activeJobs = 0;
const waiters: Array<() => void> = [];

function remember(key: string, value: Buffer) {
  if (cache.has(key)) cache.delete(key);
  cache.set(key, value);
  while (cache.size > 80) {
    const oldest = cache.keys().next().value;
    if (!oldest) break;
    cache.delete(oldest);
  }
}

function acquireJob(): Promise<void> {
  if (activeJobs < 2) {
    activeJobs += 1;
    return Promise.resolve();
  }
  return new Promise((resolve) => {
    waiters.push(() => {
      activeJobs += 1;
      resolve();
    });
  });
}

function releaseJob() {
  activeJobs -= 1;
  const next = waiters.shift();
  if (next) next();
}

function allowedSrc(src: string): boolean {
  let url: URL;
  try {
    url = new URL(src);
  } catch {
    return false;
  }
  if (url.protocol !== 'https:' && url.protocol !== 'http:') return false;
  const cdn = process.env.SPACES_CDN_URL?.trim();
  if (!cdn) return false;
  try {
    return url.host === new URL(cdn).host;
  } catch {
    return false;
  }
}

function thumbKey(src: string): string | null {
  const path = decodeURIComponent(new URL(src).pathname.replace(/^\//, ''));
  if (!path || path.includes('..') || path.includes('-w640.')) return null;
  const slash = path.lastIndexOf('/');
  const dot = path.lastIndexOf('.');
  if (dot <= slash) return null;
  return `${path.slice(0, dot)}-w640${path.slice(dot)}`;
}

@Controller('media')
export class MediaController {
  constructor(private storage: StorageService) {}

  @Get('image')
  async image(
    @Query('src') src: string,
    @Query('w') w: string,
    @Res() res: Response,
  ) {
    const width = imageWidthBucket(Number(w));
    if (!src || !allowedSrc(src)) {
      res.status(400).send('Bad image');
      return;
    }

    const key = `${width}:${src}`;
    const hit = cache.get(key);
    if (hit) {
      res.setHeader('Content-Type', 'image/webp');
      res.setHeader('Cache-Control', 'public, max-age=604800');
      res.send(hit);
      return;
    }

    await acquireJob();
    try {
      const again = cache.get(key);
      if (again) {
        res.setHeader('Content-Type', 'image/webp');
        res.setHeader('Cache-Control', 'public, max-age=604800');
        res.send(again);
        return;
      }
      const upstream = await fetch(src, { signal: AbortSignal.timeout(8000) });
      if (!upstream.ok) {
        res.status(502).send('Image failed');
        return;
      }
      const length = Number(upstream.headers.get('content-length') ?? 0);
      if (length > 15 * 1024 * 1024) {
        res.status(413).send('Too large');
        return;
      }
      const input = Buffer.from(await upstream.arrayBuffer());
      const output = await shrinkImage(input, width);
      remember(key, output);
      const storedKey = thumbKey(src);
      if (storedKey && width === 640) {
        await this.storage.uploadWithKey(output, 'image/webp', storedKey).catch(() => undefined);
      }
      res.setHeader('Content-Type', 'image/webp');
      res.setHeader('Cache-Control', 'public, max-age=604800');
      res.send(output);
    } catch {
      if (!res.headersSent) res.status(502).send('Image failed');
    } finally {
      releaseJob();
    }
  }
}
