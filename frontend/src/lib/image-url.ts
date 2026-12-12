import { getApiBase } from '@/lib/api';

/** Normalize image URLs from API (Spaces CDN, absolute, or legacy /uploads paths). */
export function resolveImageUrl(url: string | null | undefined): string | null {
  if (!url || !url.trim()) return null;
  const trimmed = url.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) return trimmed;
  if (trimmed.startsWith('//')) return `https:${trimmed}`;
  if (typeof window !== 'undefined') {
    const base = process.env.NEXT_PUBLIC_API_URL?.replace(/\/api\/v1\/?$/, '') ?? '';
    if (base) return `${base}${trimmed.startsWith('/') ? '' : '/'}${trimmed}`;
    return trimmed.startsWith('/') ? trimmed : `/${trimmed}`;
  }
  const api = process.env.NEXT_PUBLIC_API_URL?.replace(/\/$/, '') ?? 'http://localhost:4000/api/v1';
  const origin = api.replace(/\/api\/v1$/, '');
  return `${origin}${trimmed.startsWith('/') ? trimmed : `/${trimmed}`}`;
}

export function thumbImageUrl(url: string | null | undefined): string | null {
  const resolved = resolveImageUrl(url);
  if (!resolved) return null;
  if (!resolved.startsWith('http://') && !resolved.startsWith('https://')) return resolved;
  return withThumbSuffix(resolved);
}

function withThumbSuffix(url: string): string {
  const queryAt = url.indexOf('?');
  const path = queryAt === -1 ? url : url.slice(0, queryAt);
  const query = queryAt === -1 ? '' : url.slice(queryAt);
  if (path.includes('-w640.')) return url;
  const slash = path.lastIndexOf('/');
  const dot = path.lastIndexOf('.');
  if (dot <= slash) return url;
  return `${path.slice(0, dot)}-w640${path.slice(dot)}${query}`;
}

function imageWidthBucket(width: number): number {
  const steps = [160, 320, 480, 640, 960];
  for (const step of steps) {
    if (width <= step) return step;
  }
  return 960;
}

/** Smaller copy from the API. Callers fall back to resolveImageUrl if it fails. */
export function sizedImageUrl(url: string | null | undefined, width: number): string | null {
  const resolved = resolveImageUrl(url);
  if (!resolved) return null;
  if (!resolved.startsWith('http://') && !resolved.startsWith('https://')) return resolved;
  const bucket = imageWidthBucket(width);
  return `${getApiBase()}/media/image?w=${bucket}&src=${encodeURIComponent(resolved)}`;
}
