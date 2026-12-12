/**
 * One pass over stored photos. Writes a 640px sibling next to each original:
 * products/id.webp -> products/id-w640.webp
 *
 * Run from backend/: npm run thumbs
 */
import { readFileSync } from 'fs';
import { ListObjectsV2Command, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { shrinkImage } from '../src/common/utils/shrink-image';

function loadEnv() {
  try {
    const text = readFileSync('.env', 'utf8');
    for (const line of text.split('\n')) {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      const splitAt = trimmed.indexOf('=');
      if (splitAt < 0) continue;
      const key = trimmed.slice(0, splitAt).trim();
      let value = trimmed.slice(splitAt + 1).trim();
      if (
        (value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))
      ) {
        value = value.slice(1, -1);
      }
      if (!process.env[key]) process.env[key] = value;
    }
  } catch {
    // Spaces env may already be set.
  }
}

function thumbKey(key: string): string | null {
  if (key.includes('-w640.') || key.includes('..')) return null;
  const slash = key.lastIndexOf('/');
  const dot = key.lastIndexOf('.');
  if (dot <= slash) return null;
  const ext = key.slice(dot).toLowerCase();
  if (ext !== '.webp' && ext !== '.jpg' && ext !== '.jpeg' && ext !== '.png') return null;
  return `${key.slice(0, dot)}-w640.webp`;
}

async function main() {
  loadEnv();
  const endpoint = process.env.SPACES_ENDPOINT?.trim();
  const region = process.env.SPACES_REGION?.trim() ?? 'us-east-1';
  const accessKey = process.env.SPACES_ACCESS_KEY?.trim();
  const secretKey = process.env.SPACES_SECRET_KEY?.trim();
  const bucket = process.env.SPACES_BUCKET?.trim();
  if (!endpoint || !accessKey || !secretKey || !bucket) {
    throw new Error('Spaces env is missing');
  }

  const client = new S3Client({
    endpoint,
    region,
    credentials: { accessKeyId: accessKey, secretAccessKey: secretKey },
    forcePathStyle: false,
  });

  const keys: string[] = [];
  let token: string | undefined;
  do {
    const page = await client.send(
      new ListObjectsV2Command({ Bucket: bucket, ContinuationToken: token }),
    );
    for (const item of page.Contents ?? []) {
      if (item.Key) keys.push(item.Key);
    }
    token = page.IsTruncated ? page.NextContinuationToken : undefined;
  } while (token);

  const have = new Set(keys);
  const jobs = keys
    .map((key) => ({ key, thumb: thumbKey(key) }))
    .filter((job) => job.thumb && !have.has(job.thumb));

  let made = 0;
  for (let i = 0; i < jobs.length; i += 2) {
    const pair = jobs.slice(i, i + 2);
    await Promise.all(
      pair.map(async (job) => {
        const url = `${(process.env.SPACES_CDN_URL ?? '').replace(/\/$/, '')}/${job.key}`;
        const upstream = await fetch(url);
        if (!upstream.ok) return;
        const input = Buffer.from(await upstream.arrayBuffer());
        const output = await shrinkImage(input, 640);
        await client.send(
          new PutObjectCommand({
            Bucket: bucket,
            Key: job.thumb!,
            Body: output,
            ContentType: 'image/webp',
            ACL: 'public-read',
            CacheControl: 'public, max-age=31536000, immutable',
          }),
        );
        made += 1;
      }),
    );
  }

  console.log(`Thumbs written: ${made}`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
