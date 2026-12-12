'use client';

import { Heart } from 'lucide-react';
import { clsx } from 'clsx';
import { useFavorites } from '@/components/favorites/favorites-provider';
import { uz } from '@/lib/uz';

type Props = {
  businessId: string;
  className?: string;
  light?: boolean;
};

export function PlaceHeartButton({ businessId, className, light = false }: Props) {
  const favorites = useFavorites();
  const saved = favorites?.placeIds.has(businessId) ?? false;

  return (
    <button
      type="button"
      className={clsx(
        'flex items-center justify-center rounded-full active:scale-95',
        light
          ? 'h-[34px] w-[34px] bg-white/25 text-white shadow-sm backdrop-blur-md'
          : 'h-9 w-9 text-zinc-400 active:bg-zinc-100',
        className,
      )}
      aria-label={uz.favoritesAria}
      aria-pressed={saved}
      onClick={(event) => {
        event.preventDefault();
        event.stopPropagation();
        void favorites?.togglePlace(businessId);
      }}
    >
      <Heart
        size={light ? 17 : 20}
        strokeWidth={2}
        fill={saved ? '#e11d48' : 'none'}
        color={saved ? '#e11d48' : 'currentColor'}
      />
    </button>
  );
}
