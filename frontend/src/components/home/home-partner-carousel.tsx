'use client';

import Link from 'next/link';
import { ChevronRight, PersonStanding, Star } from 'lucide-react';
import { clsx } from 'clsx';
import { resolveImageUrl } from '@/lib/image-url';
import { CoverFramedImage } from '@/components/ui/cover-framed-image';
import { uz } from '@/lib/uz';
import { Skeleton } from '@/components/ui/skeleton';

const FALLBACK = [
  'bg-[#3F3F46]',
  'bg-[#52525B]',
  'bg-[#27272A]',
  'bg-[#1C1917]',
] as const;

const CARD_WIDTH = 'w-[calc(52%-6px)] min-w-[11rem] max-w-[12.25rem]';
const IMAGE_ASPECT = 'aspect-[5/4]';

export type HomePartnerCard = {
  id: string;
  name: string;
  slug: string;
  logoUrl?: string | null;
  coverUrl?: string | null;
  coverPositionX?: number;
  coverPositionY?: number;
  coverScale?: number;
  averageRating?: number | string | null;
  deliveryMinutes?: number | null;
  avgPrepMinutes?: number | null;
  minOrderAmount?: string | number | null;
};

type Props = {
  title: string;
  seeAllHref: string;
  partners: HomePartnerCard[];
  isLoading?: boolean;
};

function minOrderLabel(amount: string | number | null | undefined): string | null {
  if (amount == null || amount === '') return null;
  const n = Number(amount);
  if (!Number.isFinite(n) || n < 0) return null;
  return uz.orderFromAmount(Math.round(n).toLocaleString('uz-UZ'));
}

function timeLabel(partner: HomePartnerCard): string | null {
  const minutes = partner.deliveryMinutes ?? partner.avgPrepMinutes;
  if (typeof minutes === 'number' && minutes > 0) return `${minutes} ${uz.min}`;
  return null;
}

function ratingLabel(value: HomePartnerCard['averageRating']): string | null {
  if (value == null || value === '') return null;
  const n = Number(value);
  if (!Number.isFinite(n)) return null;
  return n.toFixed(1).replace('.', ',');
}

function PartnerFace({
  partner,
  index,
  className,
}: {
  partner: HomePartnerCard;
  index: number;
  className?: string;
}) {
  const imageUrl = resolveImageUrl(partner.coverUrl ?? partner.logoUrl);
  const rating = ratingLabel(partner.averageRating);
  const time = timeLabel(partner);
  const minOrder = minOrderLabel(partner.minOrderAmount);
  const meta = [time, minOrder].filter(Boolean).join(' · ');

  return (
    <Link
      href={`/shops/${partner.slug}`}
      className={clsx('transition active:scale-[0.98]', className)}
    >
      <div
        className={clsx(
          'relative overflow-hidden rounded-[18px] bg-zinc-200 ring-1 ring-black/[0.04]',
          IMAGE_ASPECT,
        )}
      >
        {imageUrl ? (
          <CoverFramedImage
            src={imageUrl}
            alt={partner.name}
            imageScale={partner.coverScale}
            imagePositionX={partner.coverPositionX}
            imagePositionY={partner.coverPositionY}
            sizes="196px"
            priority={index < 2}
          />
        ) : (
          <div
            className={clsx(
              'absolute inset-0 flex items-center justify-center',
              FALLBACK[index % FALLBACK.length],
            )}
          >
            <span className="text-4xl font-black text-white/40">
              {partner.name.charAt(0)}
            </span>
          </div>
        )}
      </div>

      <div className="mt-2 flex items-start justify-between gap-2">
        <h3 className="line-clamp-2 min-w-0 flex-1 text-[14px] font-extrabold uppercase leading-tight tracking-tight text-zinc-900">
          {partner.name}
        </h3>
        {rating ? (
          <span className="inline-flex shrink-0 items-center gap-0.5 pt-0.5 text-[12px] font-semibold text-zinc-800">
            <Star size={12} className="fill-amber-400 text-amber-400" strokeWidth={0} />
            {rating}
          </span>
        ) : null}
      </div>

      {meta ? (
        <p className="mt-1 flex items-center gap-1 text-[12px] font-medium text-zinc-500">
          <PersonStanding size={14} strokeWidth={2} className="shrink-0 text-zinc-400" aria-hidden />
          <span className="truncate">{meta}</span>
        </p>
      ) : null}
    </Link>
  );
}

export function HomePartnerCarousel({ title, seeAllHref, partners, isLoading }: Props) {
  if (!isLoading && partners.length === 0) return null;

  return (
    <section className="mt-6" aria-label={title}>
      <div className="mb-3 flex items-center justify-between gap-3">
        <h2 className="text-[20px] font-extrabold tracking-tight text-zinc-900">{title}</h2>
        <Link
          href={seeAllHref}
          className="flex shrink-0 items-center gap-0.5 text-[14px] font-medium text-zinc-400 transition active:opacity-70"
        >
          {uz.seeAll}
          {partners.length > 0 ? ` ${partners.length}` : ''}
          <ChevronRight size={16} strokeWidth={2.25} />
        </Link>
      </div>

      {isLoading ? (
        <div className="-mr-4 flex gap-3 overflow-hidden pr-4">
          {[1, 2].map((i) => (
            <div key={i} className={clsx(CARD_WIDTH, 'shrink-0 space-y-2')}>
              <Skeleton className={clsx(IMAGE_ASPECT, 'w-full rounded-[18px] shadow-none')} />
              <Skeleton className="h-4 w-28 shadow-none" />
              <Skeleton className="h-3 w-24 shadow-none" />
            </div>
          ))}
        </div>
      ) : partners.length === 1 ? (
        <PartnerFace partner={partners[0]} index={0} className="block w-full max-w-[16rem]" />
      ) : (
        <div className="-mr-4 flex gap-3 overflow-x-auto pr-4 pb-1 scrollbar-hide">
          {partners.map((partner, index) => (
            <PartnerFace
              key={partner.id}
              partner={partner}
              index={index}
              className={clsx(CARD_WIDTH, 'shrink-0')}
            />
          ))}
        </div>
      )}
    </section>
  );
}
