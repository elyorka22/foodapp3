'use client';

import Link from 'next/link';
import { ProductHeartButton } from '@/components/favorites/product-heart-button';
import { MenuProductImage } from '@/components/restaurant/menu-product-image';
import type { DishSearchHit } from '@/hooks/use-home-data';
import { formatSum } from '@/lib/format-sum';
import { resolveImageUrl } from '@/lib/image-url';
import { uz } from '@/lib/uz';
import { saleUnitSuffix } from '@/lib/product-sale-unit';

const weightPattern = /(\d+(?:[.,]\d+)?)\s*(?:g|г|kg|кг|ml|мл|l|л)\b/i;

export function DishSearchCard({ dish }: { dish: DishSearchHit }) {
  const business = dish.business;
  if (!business?.id) return null;
  const slug = business.slug?.trim() || business.id;
  const href = `/restaurants/${encodeURIComponent(slug)}`;
  const imageUrl = resolveImageUrl(dish.images?.[0]?.url);
  const sizes = (dish.sizes ?? []).filter((size) => size.id && size.label);
  const chooseSize = sizes.length >= 2;
  let price = Number(dish.price);
  if (chooseSize) {
    price = Number(sizes[0].price);
    for (const size of sizes) {
      const next = Number(size.price);
      if (next < price) price = next;
    }
  }
  const compare = dish.comparePrice != null ? Number(dish.comparePrice) : null;
  const hasDiscount = compare != null && compare > price;
  const note = dish.description?.trim() ?? '';
  const weightMatch = note.match(weightPattern);
  const weight = weightMatch ? weightMatch[0].replace(',', '.') : null;
  const priceLabel = chooseSize ? `${formatSum(price)} ${uz.priceFrom}` : formatSum(price);

  return (
    <Link href={href} className="flex flex-col active:opacity-90">
      <div className="relative aspect-square overflow-hidden rounded-[18px] bg-zinc-100">
        {imageUrl ? (
          <MenuProductImage src={imageUrl} alt={dish.name} />
        ) : (
          <div className="flex h-full items-center justify-center text-3xl opacity-30">🍽</div>
        )}
        <ProductHeartButton productId={dish.id} businessId={business.id} />
      </div>
      <div className="mt-2 rounded-2xl bg-zinc-200/80 px-2.5 py-2">
        <p className="line-clamp-2 text-[15px] font-extrabold leading-tight text-zinc-900">{dish.name}</p>
        {business.name ? (
          <p className="mt-0.5 truncate text-xs font-semibold text-zinc-500">{business.name}</p>
        ) : null}
        {weight ? (
          <p className="mt-0.5 text-xs text-zinc-500">{weight}</p>
        ) : note ? (
          <p className="mt-0.5 line-clamp-1 text-xs leading-snug text-zinc-500">{note}</p>
        ) : null}
        {hasDiscount && compare != null ? (
          <p className="mt-1 text-[13px] text-orange-500 line-through">{formatSum(compare)}</p>
        ) : null}
        <p className={`${hasDiscount ? 'mt-0.5' : 'mt-1'} text-[15px] font-extrabold text-zinc-900`}>
          {priceLabel}
          {saleUnitSuffix(dish.saleUnit, dish.saleGrams) ? (
            <span className="ml-1 text-[12px] font-medium text-zinc-500">
              / {saleUnitSuffix(dish.saleUnit, dish.saleGrams)}
            </span>
          ) : null}
        </p>
      </div>
    </Link>
  );
}
