'use client';

import { useMemo, useState } from 'react';
import Link from 'next/link';
import { ChevronLeft, Package } from 'lucide-react';
import type { BusinessMenuDetail } from '@/components/business/business-menu-screen';
import { ProductCard, type MenuProduct } from '@/components/restaurant/product-card';
import { RestaurantCategoryTabs } from '@/components/restaurant/restaurant-category-tabs';
import { EmptyState } from '@/components/ui/empty-state';
import { uz } from '@/lib/uz';

type Props = {
  business: BusinessMenuDetail;
  products: MenuProduct[];
  backHref: string;
};

function categoryIdOf(product: MenuProduct): string | null {
  return product.productCategoryId ?? product.productCategory?.id ?? null;
}

export function LocalShopMenu({ business, products, backHref }: Props) {
  const [activeCategoryId, setActiveCategoryId] = useState('all');
  const closed = business.isOpen === false;
  const note = business.description?.trim() ?? '';

  const categories = useMemo(() => {
    const list = [...(business.productCategories ?? [])];
    list.sort((a, b) => {
      const byOrder = (a.sortOrder ?? 0) - (b.sortOrder ?? 0);
      if (byOrder !== 0) return byOrder;
      return a.name.localeCompare(b.name);
    });
    return list;
  }, [business.productCategories]);

  const showChips = categories.length >= 2;

  const visible = useMemo(() => {
    if (!showChips || activeCategoryId === 'all') return products;
    return products.filter((product) => categoryIdOf(product) === activeCategoryId);
  }, [products, showChips, activeCategoryId]);

  const sections = useMemo(() => {
    if (!showChips || activeCategoryId !== 'all') return null;
    return categories
      .map((category) => ({
        category,
        products: products.filter((product) => categoryIdOf(product) === category.id),
      }))
      .filter((section) => section.products.length > 0);
  }, [showChips, activeCategoryId, categories, products]);

  return (
    <div className="mx-auto min-h-screen max-w-lg bg-background pb-24">
      <header className="px-4 pb-2 pt-[calc(env(safe-area-inset-top,0px)+10px)]">
        <div className="flex items-center gap-3">
          <Link
            href={backHref}
            className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full border border-zinc-200 bg-white text-zinc-800 active:scale-95"
            aria-label={uz.back}
          >
            <ChevronLeft size={22} strokeWidth={2} />
          </Link>
          <h1 className="min-w-0 flex-1 text-[22px] font-extrabold tracking-tight text-zinc-900">
            {business.name}
          </h1>
        </div>
        {note ? (
          <p className="mt-2 truncate text-sm text-zinc-500">{note}</p>
        ) : null}
        {closed ? (
          <p className="mt-2 text-sm font-bold text-red-600">{uz.deliveryTimeEnded}</p>
        ) : null}
      </header>

      <div className="px-3 pt-3">
        {showChips ? (
          <RestaurantCategoryTabs
            categories={categories}
            activeId={activeCategoryId}
            onChange={setActiveCategoryId}
          />
        ) : null}

        {visible.length === 0 ? (
          <EmptyState icon={Package} title={uz.menuEmpty} description={uz.menuEmptyHint} className="mt-8" />
        ) : sections && sections.length > 0 ? (
          <div className="space-y-6 pb-4">
            {sections.map((section) => (
              <section key={section.category.id}>
                <h2 className="mb-3 text-[18px] font-extrabold tracking-tight text-zinc-900">
                  {section.category.name}
                </h2>
                <div className="grid grid-cols-2 gap-x-3 gap-y-3">
                  {section.products.map((product) => (
                    <ProductCard
                      key={product.id}
                      product={product}
                      restaurantId={business.id}
                      restaurantName={business.name}
                      disabled={closed}
                    />
                  ))}
                </div>
              </section>
            ))}
          </div>
        ) : (
          <div className="grid grid-cols-2 gap-x-3 gap-y-3 pb-4">
            {visible.map((product) => (
              <ProductCard
                key={product.id}
                product={product}
                restaurantId={business.id}
                restaurantName={business.name}
                disabled={closed}
              />
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
