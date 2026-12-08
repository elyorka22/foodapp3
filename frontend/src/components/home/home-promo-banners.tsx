'use client';

import { useEffect, useRef } from 'react';
import Link from 'next/link';
import { resolveImageUrl } from '@/lib/image-url';
import { CoverFramedImage } from '@/components/ui/cover-framed-image';
import { Skeleton } from '@/components/ui/skeleton';
import type { HomeBanner } from '@/hooks/use-home-data';
import { uz } from '@/lib/uz';

type Props = {
  banners: HomeBanner[];
  isLoading?: boolean;
};

/**
 * Special-offers strip without island — edge-flush, ~7:2 like «Верните до 750».
 * PROMO canonical; HERO for legacy.
 */
function promoList(banners: HomeBanner[]): HomeBanner[] {
  return banners
    .filter((b) => resolveImageUrl(b.imageUrl))
    .filter((b) => {
      const p = b.placement ?? 'PROMO';
      return p === 'PROMO' || p === 'HERO';
    })
    .slice()
    .sort((a, b) => (a.sortOrder ?? 0) - (b.sortOrder ?? 0));
}

const slideClass =
  'relative aspect-[7/2] w-full min-w-full shrink-0 snap-center overflow-hidden rounded-[24px] bg-zinc-200';

const AUTO_MS = 5000;

export function HomePromoBanners({ banners, isLoading }: Props) {
  const slides = promoList(banners);
  const scrollerRef = useRef<HTMLDivElement>(null);
  const indexRef = useRef(0);
  const pausedRef = useRef(false);

  useEffect(() => {
    const el = scrollerRef.current;
    if (!el || slides.length < 2) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;

    indexRef.current = 0;
    let settleTimer = 0;
    const onScroll = () => {
      window.clearTimeout(settleTimer);
      settleTimer = window.setTimeout(() => {
        if (el.clientWidth <= 0) return;
        indexRef.current = Math.round(el.scrollLeft / el.clientWidth);
      }, 120);
    };
    el.addEventListener('scroll', onScroll, { passive: true });

    const timer = window.setInterval(() => {
      if (pausedRef.current) return;
      const next = (indexRef.current + 1) % slides.length;
      indexRef.current = next;
      const child = el.children[next] as HTMLElement | undefined;
      if (!child) return;
      el.scrollTo({ left: child.offsetLeft, behavior: 'smooth' });
    }, AUTO_MS);

    return () => {
      window.clearInterval(timer);
      window.clearTimeout(settleTimer);
      el.removeEventListener('scroll', onScroll);
    };
  }, [isLoading, slides.length]);

  if (isLoading) {
    return (
      <section className="mt-5" aria-label={uz.specialOffers}>
        <Skeleton className={`${slideClass} shadow-none`} />
      </section>
    );
  }

  if (!slides.length) return null;

  return (
    <section className="mt-5" aria-label={uz.specialOffers}>
      <div
        ref={scrollerRef}
        className="relative flex snap-x snap-mandatory overflow-x-auto scrollbar-hide"
        onPointerDown={() => {
          pausedRef.current = true;
        }}
        onPointerUp={() => {
          pausedRef.current = false;
        }}
        onPointerCancel={() => {
          pausedRef.current = false;
        }}
        onPointerLeave={() => {
          pausedRef.current = false;
        }}
      >
        {slides.map((banner, index) => {
          const src = resolveImageUrl(banner.imageUrl)!;
          const href = banner.linkUrl?.trim() || '';
          const title = banner.title?.trim();
          const slide = (
            <>
              <CoverFramedImage
                src={src}
                alt={title || uz.specialOffers}
                imageScale={banner.imageScale}
                imagePositionX={banner.imagePositionX}
                imagePositionY={banner.imagePositionY}
                sizes="(max-width: 430px) 100vw, 430px"
                priority={index === 0}
              />
              {title ? (
                <>
                  <div className="absolute inset-0 z-[1] bg-gradient-to-t from-black/55 via-transparent to-transparent" />
                  <p className="absolute bottom-3 left-3 right-3 z-[1] line-clamp-2 text-[15px] font-bold text-white">
                    {title}
                  </p>
                </>
              ) : null}
            </>
          );

          if (!href) {
            return (
              <div key={banner.id} className={slideClass}>
                {slide}
              </div>
            );
          }

          return (
            <Link
              key={banner.id}
              href={href}
              className={`${slideClass} transition active:scale-[0.99]`}
            >
              {slide}
            </Link>
          );
        })}
      </div>
    </section>
  );
}
