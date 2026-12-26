'use client';

import Link from 'next/link';
import { Heart } from 'lucide-react';
import { EmptyState } from '@/components/ui/empty-state';
import { useFavorites } from '@/components/favorites/favorites-provider';
import { resolveImageUrl } from '@/lib/image-url';
import { formatSum } from '@/lib/format-sum';
import { uz } from '@/lib/uz';

export default function FavoritesPage() {
  const favorites = useFavorites();
  const items = favorites?.items ?? [];

  return (
    <main className="mx-auto min-h-screen max-w-lg bg-background px-4 pb-8 pt-[calc(env(safe-area-inset-top,0px)+12px)]">
      <h1 className="text-xl font-bold text-zinc-900">{uz.favoritesTitle}</h1>
      {items.length === 0 ? (
        <div className="mt-6">
          <EmptyState
            mood="pensive"
            title={uz.favoritesEmpty}
            description={uz.favoritesEmptyHint}
          />
        </div>
      ) : (
        <ul className="mt-4 space-y-3">
          {items.map((item) => {
            const imageUrl = resolveImageUrl(item.product?.imageUrl);
            const href =
              item.business.kind === 'RESTAURANT'
                ? `/restaurants/${item.business.slug}`
                : `/shops/${item.business.slug}`;
            const title = item.product?.name || item.business.name;
            return (
              <li key={item.id}>
                <div className="flex items-center gap-3 rounded-2xl bg-white p-2.5">
                  <Link href={href} className="flex min-w-0 flex-1 items-center gap-3">
                    <span className="relative h-[72px] w-[72px] shrink-0 overflow-hidden rounded-xl bg-zinc-100">
                      {imageUrl ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img src={imageUrl} alt="" className="h-full w-full object-cover" />
                      ) : (
                        <span className="flex h-full items-center justify-center text-2xl">🍽</span>
                      )}
                    </span>
                    <span className="min-w-0">
                      <span className="block truncate text-[15px] font-bold text-zinc-900">
                        {title}
                      </span>
                      {item.product ? (
                        <span className="mt-0.5 block truncate text-[13px] text-zinc-500">
                          {item.business.name}
                        </span>
                      ) : null}
                      {item.product ? (
                        <>
                          {item.product.comparePrice != null &&
                          Number(item.product.comparePrice) > Number(item.product.price) ? (
                            <span className="mt-1 block text-[12px] text-zinc-400 line-through">
                              {formatSum(item.product.comparePrice)}
                            </span>
                          ) : null}
                          <span className="mt-1 block text-[14px] font-bold text-primary">
                            {formatSum(item.product.price)}
                          </span>
                        </>
                      ) : null}
                    </span>
                  </Link>
                  <button
                    type="button"
                    aria-label={uz.favoritesAria}
                    className="flex h-10 w-10 items-center justify-center text-rose-600"
                    onClick={() => {
                      if (item.productId) {
                        void favorites?.toggle(item.productId, item.businessId);
                      } else {
                        void favorites?.togglePlace(item.businessId);
                      }
                    }}
                  >
                    <Heart size={20} fill="#e11d48" color="#e11d48" />
                  </button>
                </div>
              </li>
            );
          })}
        </ul>
      )}
    </main>
  );
}
