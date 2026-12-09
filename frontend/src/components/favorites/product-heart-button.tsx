'use client';

import { Heart } from 'lucide-react';
import { useFavorites } from '@/components/favorites/favorites-provider';
import { uz } from '@/lib/uz';

type Props = {
  productId: string;
  businessId: string;
};

export function ProductHeartButton({ productId, businessId }: Props) {
  const favorites = useFavorites();
  const saved = favorites?.ids.has(productId) ?? false;

  return (
    <button
      type="button"
      className="absolute right-2 top-2 flex h-8 w-8 items-center justify-center rounded-full bg-white/90 text-zinc-700 shadow-sm active:scale-95"
      aria-label={uz.favoritesAria}
      aria-pressed={saved}
      onClick={(event) => {
        event.preventDefault();
        event.stopPropagation();
        if (!favorites) {
          window.location.href = '/profile';
          return;
        }
        void favorites.toggle(productId, businessId);
      }}
    >
      <Heart
        size={18}
        strokeWidth={2}
        fill={saved ? '#e11d48' : 'none'}
        color={saved ? '#e11d48' : 'currentColor'}
      />
    </button>
  );
}
