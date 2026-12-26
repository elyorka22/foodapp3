'use client';

import { useState } from 'react';
import { Minus, Plus } from 'lucide-react';
import { ProductHeartButton } from '@/components/favorites/product-heart-button';
import { clsx } from 'clsx';
import { resolveImageUrl } from '@/lib/image-url';
import { formatSum } from '@/lib/format-sum';
import { uz } from '@/lib/uz';
import { addToCart as addLine, useCartStore } from '@/store/cart';
import { MenuProductImage } from '@/components/restaurant/menu-product-image';
import { saleUnitSuffix } from '@/lib/product-sale-unit';

export type MenuProduct = {
  id: string;
  name: string;
  price: string | number;
  comparePrice?: string | number | null;
  saleUnit?: string | null;
  saleGrams?: number | null;
  description?: string | null;
  dishCategoryId?: string | null;
  productCategoryId?: string | null;
  dishCategory?: { id: string; name: string } | null;
  productCategory?: { id: string; name: string } | null;
  imageUrl?: string | null;
  images?: { url: string; isPrimary?: boolean }[];
  sizes?: {
    id: string;
    label: string;
    price: string | number;
    comparePrice?: string | number | null;
    detail?: string | null;
  }[];
};

type Props = {
  product: MenuProduct;
  restaurantId: string;
  restaurantName?: string;
  disabled?: boolean;
};

function productImage(product: MenuProduct): string | null {
  const primary = product.images?.find((i) => i.isPrimary) ?? product.images?.[0];
  return resolveImageUrl(product.imageUrl) ?? resolveImageUrl(primary?.url);
}

function parseWeight(description?: string | null): string | null {
  if (!description) return null;
  const match = description.match(/(\d+(?:[.,]\d+)?)\s*(?:g|г|kg|кг|ml|мл|l|л)\b/i);
  return match ? match[0].replace(',', '.') : null;
}

function discountAmount(price: number, compare: number): number | null {
  if (compare <= price) return null;
  return compare - price;
}

export function ProductCard({ product, restaurantId, restaurantName, disabled }: Props) {
  const sizes = (product.sizes ?? []).filter((size) => size.id && size.label);
  const chooseSize = sizes.length >= 2;
  const [sheetMode, setSheetMode] = useState<'size' | 'info' | null>(null);
  const [pickedId, setPickedId] = useState(sizes[0]?.id ?? '');
  const [sheetQty, setSheetQty] = useState(1);
  const quantity = useCartStore(
    (s) =>
      chooseSize
        ? 0
        : s.items.find((i) => i.productId === product.id && !i.sizeId)?.quantity ?? 0,
  );
  const decrementItem = useCartStore((s) => s.decrementItem);

  const imageUrl = productImage(product);
  let price = Number(product.price);
  if (chooseSize) {
    price = Number(sizes[0].price);
    for (const size of sizes) {
      const next = Number(size.price);
      if (next < price) price = next;
    }
  }
  const compare = product.comparePrice != null ? Number(product.comparePrice) : null;
  const hasDiscount = compare != null && compare > price;
  const discount = hasDiscount ? discountAmount(price, compare!) : null;
  const weight = parseWeight(product.description);
  const note = product.description?.trim() ?? '';
  const canOpenDetails = chooseSize || note.length > 0;

  const openDetails = () => {
    if (chooseSize) {
      setPickedId(sizes[0]?.id ?? '');
      setSheetQty(1);
      setSheetMode('size');
      return;
    }
    if (!note) return;
    setSheetQty(1);
    setSheetMode('info');
  };

  const addToCart = (e: React.MouseEvent) => {
    e.preventDefault();
    e.stopPropagation();
    if (disabled) return;
    if (chooseSize) {
      setPickedId(sizes[0]?.id ?? '');
      setSheetQty(1);
      setSheetMode('size');
      return;
    }
    addLine({
      productId: product.id,
      name: product.name,
      price,
      restaurantId,
      imageUrl: imageUrl ?? null,
      restaurantName: restaurantName ?? null,
    });
  };

  const removeFromCart = (e: React.MouseEvent) => {
    e.preventDefault();
    e.stopPropagation();
    if (disabled) return;
    decrementItem(product.id);
  };

  return (
    <article className="flex flex-col">
      <div className="relative aspect-square overflow-hidden rounded-[18px] bg-zinc-100">
        {imageUrl ? (
          <MenuProductImage src={imageUrl} alt={product.name} />
        ) : (
          <div className="flex h-full items-center justify-center bg-zinc-100 text-3xl opacity-30">
            🍽
          </div>
        )}

        {discount != null && discount > 0 && (
          <span className="absolute left-2 top-2 rounded-full bg-emerald-500 px-2 py-0.5 text-[11px] font-bold text-white">
            −{formatSum(discount)}
          </span>
        )}

        <ProductHeartButton productId={product.id} businessId={restaurantId} />

        {quantity === 0 ? (
          <button
            type="button"
            disabled={disabled}
            onClick={addToCart}
            className={clsx(
              'absolute bottom-2 right-2 flex h-9 w-9 items-center justify-center rounded-full bg-white text-zinc-900 shadow-[0_4px_14px_rgba(15,23,42,0.18)] transition active:scale-95',
              disabled && 'opacity-40',
            )}
            aria-label={uz.addToCart}
          >
            <Plus size={20} strokeWidth={2.5} />
          </button>
        ) : (
          <div
            className={clsx(
              'absolute bottom-2 right-2 flex items-center rounded-full bg-white text-zinc-900 shadow-[0_4px_14px_rgba(15,23,42,0.18)]',
              disabled && 'opacity-40',
            )}
          >
            <button
              type="button"
              disabled={disabled}
              onClick={removeFromCart}
              className="flex h-9 w-8 items-center justify-center rounded-l-full active:bg-zinc-100"
              aria-label={uz.remove}
            >
              <Minus size={18} strokeWidth={2.5} />
            </button>
            <span className="min-w-[1.1rem] text-center text-sm font-bold tabular-nums">
              {quantity}
            </span>
            <button
              type="button"
              disabled={disabled}
              onClick={addToCart}
              className="flex h-9 w-8 items-center justify-center rounded-r-full active:bg-zinc-100"
              aria-label={uz.addToCart}
            >
              <Plus size={18} strokeWidth={2.5} />
            </button>
          </div>
        )}
      </div>

      {canOpenDetails ? (
        <button
          type="button"
          onClick={openDetails}
          className="mt-2 w-full rounded-2xl bg-zinc-200/80 px-2.5 py-2 text-left"
        >
          <CardText
            name={product.name}
            weight={weight}
            note={note}
            priceLabel={chooseSize ? `${formatSum(price)} ${uz.priceFrom}` : formatSum(price)}
            saleUnit={saleUnitSuffix(product.saleUnit, product.saleGrams)}
            hasDiscount={hasDiscount}
            compare={compare}
          />
        </button>
      ) : (
        <div className="mt-2 rounded-2xl bg-zinc-200/80 px-2.5 py-2">
          <CardText
            name={product.name}
            weight={weight}
            note={note}
            priceLabel={chooseSize ? `${formatSum(price)} ${uz.priceFrom}` : formatSum(price)}
            saleUnit={saleUnitSuffix(product.saleUnit, product.saleGrams)}
            hasDiscount={hasDiscount}
            compare={compare}
          />
        </div>
      )}
      {sheetMode ? (
        <div
          className="fixed inset-0 z-50 flex items-end justify-center bg-black/40"
          onClick={() => setSheetMode(null)}
        >
          <div
            className="w-full max-w-lg rounded-t-3xl bg-white p-4 pb-[calc(1rem+env(safe-area-inset-bottom))]"
            onClick={(event) => event.stopPropagation()}
          >
            <h3 className="text-lg font-extrabold text-zinc-900">{product.name}</h3>
            {note ? <p className="mt-1 text-sm text-zinc-500">{note}</p> : null}
            {sheetMode === 'info' ? (
              <div className="mt-4">
                {hasDiscount && compare != null ? (
                  <p className="text-[13px] font-medium text-orange-500 line-through">
                    {formatSum(compare * sheetQty)}
                  </p>
                ) : null}
                <p className="text-sm font-bold text-zinc-900">{formatSum(price * sheetQty)}</p>
              </div>
            ) : null}
            {sheetMode === 'size' ? (
            <div className="mt-4 flex flex-wrap gap-2">
              {sizes.map((size) => {
                const selected = size.id === pickedId;
                return (
                  <button
                    key={size.id}
                    type="button"
                    onClick={() => setPickedId(size.id)}
                    className={clsx(
                      'rounded-xl border px-3 py-2 text-left',
                      selected ? 'border-zinc-900 bg-zinc-100' : 'border-zinc-200 bg-white',
                    )}
                  >
                    {size.comparePrice != null && Number(size.comparePrice) > Number(size.price) ? (
                      <span className="block text-xs text-orange-500 line-through">
                        {formatSum(Number(size.comparePrice))}
                      </span>
                    ) : null}
                    <span className="block text-sm font-bold">{formatSum(Number(size.price))}</span>
                    <span className="block text-xs text-zinc-500">
                      {size.detail ? `${size.label} · ${size.detail}` : size.label}
                    </span>
                  </button>
                );
              })}
            </div>
            ) : null}
            <div className="mt-4 flex items-center gap-3">
              <button
                type="button"
                className="flex h-10 w-10 items-center justify-center rounded-full border border-zinc-200"
                onClick={() => setSheetQty((qty) => Math.max(1, qty - 1))}
                aria-label={uz.remove}
              >
                <Minus size={18} />
              </button>
              <span className="min-w-6 text-center font-bold">{sheetQty}</span>
              <button
                type="button"
                className="flex h-10 w-10 items-center justify-center rounded-full border border-zinc-200"
                onClick={() => setSheetQty((qty) => Math.min(99, qty + 1))}
                aria-label={uz.addToCart}
              >
                <Plus size={18} />
              </button>
            </div>
            <button
              type="button"
              className="mt-4 w-full rounded-2xl bg-zinc-900 py-3 text-base font-bold text-white"
              disabled={disabled}
              onClick={() => {
                if (disabled) return;
                if (sheetMode === 'info') {
                  addLine(
                    {
                      productId: product.id,
                      name: product.name,
                      price,
                      restaurantId,
                      imageUrl: imageUrl ?? null,
                      restaurantName: restaurantName ?? null,
                    },
                    sheetQty,
                  );
                  setSheetMode(null);
                  return;
                }
                const size = sizes.find((row) => row.id === pickedId) ?? sizes[0];
                if (!size) return;
                addLine(
                  {
                    productId: product.id,
                    sizeId: size.id,
                    name: `${product.name}, ${size.label}`,
                    price: Number(size.price),
                    restaurantId,
                    imageUrl: imageUrl ?? null,
                    restaurantName: restaurantName ?? null,
                  },
                  sheetQty,
                );
                setSheetMode(null);
              }}
            >
              {uz.addToCart}
            </button>
          </div>
        </div>
      ) : null}
    </article>
  );
}

function CardText({
  name,
  weight,
  note,
  priceLabel,
  saleUnit,
  hasDiscount,
  compare,
}: {
  name: string;
  weight: string | null;
  note: string;
  priceLabel: string;
  saleUnit?: string | null;
  hasDiscount: boolean;
  compare: number | null;
}) {
  return (
    <>
      <p className="line-clamp-2 text-[15px] font-extrabold leading-tight text-zinc-900">{name}</p>
      {weight ? (
        <p className="mt-0.5 text-xs text-zinc-500">{weight}</p>
      ) : note ? (
        <p className="mt-0.5 line-clamp-1 text-xs leading-snug text-zinc-500">{note}</p>
      ) : null}
      {hasDiscount && compare != null ? (
        <p className="mt-1 text-[13px] text-orange-500 line-through">{formatSum(compare)}</p>
      ) : null}
      <p className={`${hasDiscount ? 'mt-0.5' : 'mt-1'} text-[15px] font-extrabold leading-tight text-zinc-900`}>
        {priceLabel}
        {saleUnit && saleUnit !== 'dona' ? (
          <span className="ml-1 text-[12px] font-medium text-zinc-500">/ {saleUnit}</span>
        ) : null}
      </p>
    </>
  );
}
