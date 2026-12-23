// sharp is CommonJS. A default import compiles to sharp.default, which is missing.
import sharp = require('sharp');

const ALLOWED_WIDTHS = [160, 320, 480, 640, 960];

export function imageWidthBucket(width: number): number {
  const value = Number.isFinite(width) ? width : 640;
  for (const step of ALLOWED_WIDTHS) {
    if (value <= step) return step;
  }
  return 960;
}

/** Makes a phone-sized WebP. Never enlarges a picture that is already small. */
export async function shrinkImage(buffer: Buffer, width = 1280): Promise<Buffer> {
  return sharp(buffer)
    .rotate()
    .resize(width, width, { fit: 'inside', withoutEnlargement: true })
    .webp({ quality: 75 })
    .toBuffer();
}
