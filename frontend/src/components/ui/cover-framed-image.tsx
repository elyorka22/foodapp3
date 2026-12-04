'use client';

import { useLayoutEffect, useRef, useState } from 'react';
import Image from 'next/image';
import { coverDrawBox } from '@/lib/category-image-style';

type Props = {
  src: string;
  alt: string;
  imageScale?: number | null;
  imagePositionX?: number | null;
  imagePositionY?: number | null;
  sizes?: string;
  priority?: boolean;
};

/**
 * Fills the parent (the parent must be `relative`).
 * 100% matches a cover crop. Lower scale draws more of the photo.
 */
export function CoverFramedImage({
  src,
  alt,
  imageScale,
  imagePositionX,
  imagePositionY,
  sizes,
  priority,
}: Props) {
  const frameRef = useRef<HTMLSpanElement>(null);
  const [frame, setFrame] = useState({ width: 0, height: 0 });
  const [natural, setNatural] = useState<{ width: number; height: number } | null>(null);

  useLayoutEffect(() => {
    const el = frameRef.current;
    if (!el) return;
    const measure = () => {
      setFrame({ width: el.clientWidth, height: el.clientHeight });
    };
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  const ready =
    natural != null &&
    natural.width > 0 &&
    natural.height > 0 &&
    frame.width > 0 &&
    frame.height > 0;

  const box = ready
    ? coverDrawBox({
        frameWidth: frame.width,
        frameHeight: frame.height,
        imageWidth: natural.width,
        imageHeight: natural.height,
        imageScale,
        imagePositionX,
        imagePositionY,
      })
    : null;

  return (
    <span ref={frameRef} className="absolute inset-0 overflow-hidden">
      {box ? (
        <Image
          src={src}
          alt={alt}
          width={natural!.width}
          height={natural!.height}
          sizes={sizes}
          priority={priority}
          style={{
            position: 'absolute',
            left: box.left,
            top: box.top,
            width: box.width,
            height: box.height,
            maxWidth: 'none',
          }}
        />
      ) : (
        <Image
          src={src}
          alt={alt}
          fill
          sizes={sizes}
          priority={priority}
          className="object-cover"
          onLoad={(event) => {
            const img = event.currentTarget as HTMLImageElement;
            setNatural({ width: img.naturalWidth, height: img.naturalHeight });
          }}
        />
      )}
    </span>
  );
}
