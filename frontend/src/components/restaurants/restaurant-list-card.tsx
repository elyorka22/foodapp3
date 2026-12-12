'use client';

import { useState } from 'react';
import Link from 'next/link';
import { Bolt } from 'lucide-react';
import { clsx } from 'clsx';
import { resolveImageUrl, sizedImageUrl, thumbImageUrl } from '@/lib/image-url';
import { formatSum } from '@/lib/format-sum';
import { restaurantDeliveryLabel } from '@/lib/restaurant-card-meta';
import { restaurantPublicPath } from '@/lib/restaurant-url';
import type { HomeRestaurant } from '@/hooks/use-home-data';

const TILES = [
  'bg-emerald-600',
  'bg-blue-700',
  'bg-red-600',
  'bg-orange-600',
  'bg-teal-700',
  'bg-violet-600',
] as const;

function tileClass(name: string): string {
  let hash = 0;
  for (let i = 0; i < name.length; i += 1) {
    hash = (hash + name.charCodeAt(i)) % TILES.length;
  }
  return TILES[hash];
}

type Props = {
  restaurant: HomeRestaurant;
  index?: number;
  href?: string;
};

export function RestaurantListCard({ restaurant, href }: Props) {
  const imageUrl = resolveImageUrl(restaurant.logoUrl);
  const [step, setStep] = useState<'thumb' | 'media' | 'full'>('thumb');
  const shown =
    step === 'thumb'
      ? thumbImageUrl(restaurant.logoUrl) ?? imageUrl
      : step === 'media'
        ? sizedImageUrl(restaurant.logoUrl, 320) ?? imageUrl
        : imageUrl;
  const link = href ?? restaurantPublicPath(restaurant);
  const delivery = restaurantDeliveryLabel(restaurant);
  const minOrder =
    restaurant.minOrderAmount != null && restaurant.minOrderAmount !== ''
      ? Number(restaurant.minOrderAmount)
      : null;
  const minLabel =
    minOrder != null && Number.isFinite(minOrder) && minOrder >= 0
      ? `${formatSum(minOrder)}dan`
      : null;
  const letter = restaurant.name.charAt(0).toUpperCase() || 'R';
  const description = restaurant.description?.trim() ?? '';

  return (
    <Link href={link} className="flex items-center gap-3 py-1 active:opacity-80">
      <div className="relative h-[95px] w-[150px] shrink-0 overflow-hidden rounded-2xl bg-zinc-200">
        {imageUrl ? (
          // Logos are small remote files; a plain img keeps the row simple.
          // eslint-disable-next-line @next/next/no-img-element
          <img
            src={shown ?? undefined}
            alt=""
            className="h-full w-full object-cover"
            onError={() => setStep((current) => (current === 'thumb' ? 'media' : 'full'))}
          />
        ) : (
          <div
            className={clsx(
              'flex h-full w-full items-center justify-center text-[22px] font-extrabold text-white',
              tileClass(restaurant.name),
            )}
          >
            {letter}
          </div>
        )}
      </div>

      <div className="min-w-0 flex-1 pt-0.5">
        <h3 className="line-clamp-2 text-[20px] font-extrabold leading-tight text-zinc-900">
          {restaurant.name}
        </h3>
        {description ? (
          <p className="mt-1 line-clamp-2 text-[16px] font-medium leading-snug text-zinc-500">
            {description}
          </p>
        ) : null}
        <p className="mt-1.5 flex items-center gap-1 text-[16px] font-semibold text-zinc-500">
          <Bolt size={18} className="shrink-0 text-zinc-400" aria-hidden />
          <span className="truncate">
            {delivery}
            {minLabel ? ` · ${minLabel}` : ''}
          </span>
        </p>
      </div>
    </Link>
  );
}
