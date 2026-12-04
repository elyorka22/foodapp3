import type { CSSProperties } from 'react';
import { coverObjectPosition } from '@/lib/cover-position';

function clamp(n: number, min: number, max: number) {
  return Math.min(max, Math.max(min, Math.round(n)));
}

export type CategoryImageFraming = {
  imageScale?: number | null;
  imagePositionX?: number | null;
  imagePositionY?: number | null;
};

export type CategoryImageFit = 'cover' | 'contain';

type StyleOptions = {
  /** `contain` letterboxes on white; `cover` crops to fill (default). */
  fit?: CategoryImageFit;
};

export const minImageScale = 50;
export const maxImageScale = 200;

/**
 * Where to paint the photo inside a frame.
 * 100% is the same crop as object-fit: cover. A lower percent draws the photo
 * smaller, so more of it fits in the frame.
 */
export function coverDrawBox(input: {
  frameWidth: number;
  frameHeight: number;
  imageWidth: number;
  imageHeight: number;
  imageScale?: number | null;
  imagePositionX?: number | null;
  imagePositionY?: number | null;
}) {
  const user = clamp(input.imageScale ?? 100, minImageScale, maxImageScale) / 100;
  const x = clamp(input.imagePositionX ?? 50, 0, 100) / 100;
  const y = clamp(input.imagePositionY ?? 50, 0, 100) / 100;
  const coverW = input.frameWidth / input.imageWidth;
  const coverH = input.frameHeight / input.imageHeight;
  const cover = coverW > coverH ? coverW : coverH;
  const width = input.imageWidth * cover * user;
  const height = input.imageHeight * cover * user;
  return {
    left: input.frameWidth * x - width * x,
    top: input.frameHeight * y - height * y,
    width,
    height,
  };
}

/**
 * CSS for framed cover images: zoom + focal point.
 *
 * 100–200% zooms a cover crop. Below 100% the photo is drawn smaller
 * (see coverDrawBox / CoverFramedImage) so it can fit in the frame.
 * Category tiles that letterbox should pass `fit: 'contain'`.
 */
export function categoryImageStyle(
  framing: CategoryImageFraming,
  options: StyleOptions = {},
): CSSProperties {
  const fit = options.fit ?? 'cover';
  const x = clamp(framing.imagePositionX ?? 50, 0, 100);
  const y = clamp(framing.imagePositionY ?? 50, 0, 100);
  const scale = clamp(framing.imageScale ?? 100, minImageScale, maxImageScale) / 100;
  return {
    objectFit: fit,
    objectPosition: coverObjectPosition(x, y),
    transform: scale === 1 ? undefined : `scale(${scale})`,
    transformOrigin: `${x}% ${y}%`,
  };
}

/**
 * Pan + zoom for square-ish tiles (store categories).
 *
 * The image is clipped by the tile: left/top move it so part can sit outside
 * the rounded frame (only the visible slice remains). Scale is independent —
 * only the Masshtab slider changes zoom.
 */
export function categoryImagePanStyle(
  framing: CategoryImageFraming,
): CSSProperties {
  const scale = clamp(framing.imageScale ?? 100, minImageScale, maxImageScale) / 100;
  const x = clamp(framing.imagePositionX ?? 50, 0, 100);
  const y = clamp(framing.imagePositionY ?? 50, 0, 100);
  return {
    position: 'absolute',
    left: `${x}%`,
    top: `${y}%`,
    transform: `translate(-50%, -50%) scale(${scale})`,
    transformOrigin: 'center center',
    width: '100%',
    height: '100%',
    maxWidth: 'none',
    objectFit: 'cover',
  };
}
