'use client';

import { useMemo, useState } from 'react';
import { useRouter } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import { ShoppingCart, Package } from 'lucide-react';
import { api } from '@/lib/api';
import { isRestaurantKind } from '@/lib/business-kind';
import { resolveImageUrl } from '@/lib/image-url';
import { useCartStore } from '@/store/cart';
import { useHomeBanners } from '@/hooks/use-home-data';
import { useDishCategories } from '@/hooks/use-dish-categories';
import { BannerSlotCarousel } from '@/components/home/banner-slot-carousel';
import { RestaurantMenuHeader } from '@/components/restaurant/restaurant-menu-header';
import { RestaurantCategoryTabs } from '@/components/restaurant/restaurant-category-tabs';
import { ProductCard, type MenuProduct } from '@/components/restaurant/product-card';
import { Skeleton } from '@/components/ui/skeleton';
import { EmptyState } from '@/components/ui/empty-state';
import { uz } from '@/lib/uz';

type MenuCategory = {
  id: string;
  name: string;
  slug?: string;
  sortOrder?: number;
  imageUrl?: string | null;
  imageScale?: number | null;
  imagePositionX?: number | null;
  imagePositionY?: number | null;
};

export type BusinessMenuDetail = {
  id: string;
  name: string;
  description?: string | null;
  kind?: string;
  isOpen?: boolean;
  closesAt?: string | null;
  closingSoon?: boolean;
  phone?: string | null;
  logoUrl?: string | null;
  coverUrl?: string | null;
  commissionRate?: number;
  address?: string | null;
  averageRating?: number | null;
  reviewCount?: number | null;
  deliveryMinutes?: number | null;
  minOrderAmount?: number | null;
  businessType?: {
    id?: string;
    name?: string;
    slug?: string;
    allCategoriesImageUrl?: string | null;
    allCategoriesImageScale?: number | null;
    allCategoriesImagePositionX?: number | null;
    allCategoriesImagePositionY?: number | null;
  } | null;
  productCategories?: MenuCategory[];
  products: MenuProduct[];
};

type Props = {
  slug: string;
  backHref?: string;
};

function productMenuCategoryId(
  p: MenuProduct,
  restaurant: boolean,
): string | null {
  if (restaurant) {
    return (p as MenuProduct & { dishCategoryId?: string }).dishCategoryId ?? null;
  }
  return (p as MenuProduct & { productCategoryId?: string }).productCategoryId ?? null;
}

export function BusinessMenuScreen({ slug, backHref = '/' }: Props) {
  const router = useRouter();
  const cartCount = useCartStore((s) => s.items.reduce((n, i) => n + i.quantity, 0));
  const [activeCategoryId, setActiveCategoryId] = useState('all');
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');

  const { data: business, isLoading, isError, refetch } = useQuery({
    queryKey: ['business-menu', slug],
    queryFn: () => api<BusinessMenuDetail>(`/restaurants/${encodeURIComponent(slug)}`),
    enabled: Boolean(slug),
    retry: 1,
    staleTime: 60_000,
  });

  const bannersQuery = useHomeBanners();
  const dishCategories = useDishCategories();
  const restaurant = isRestaurantKind(business?.kind);

  const restaurantBanners = useMemo(() => {
    if (!business?.id) return [];
    return (bannersQuery.data ?? [])
      .filter((b) => b.restaurantId === business.id)
      .filter((b) => Boolean(resolveImageUrl(b.imageUrl)))
      .slice()
      .sort((a, b) => (a.sortOrder ?? 0) - (b.sortOrder ?? 0));
  }, [bannersQuery.data, business?.id]);

  const { data: fallbackProducts } = useQuery({
    queryKey: ['business-products', business?.id],
    queryFn: () => api<MenuProduct[]>(`/products?restaurantId=${business!.id}`),
    enabled: Boolean(business?.id) && business?.products == null,
    staleTime: 60_000,
  });

  const categories: MenuCategory[] = useMemo(() => {
    if (!business) return [];
    const list = business.productCategories ?? [];
    if (!restaurant) return list;
    const orderById = new Map<string, number>();
    (dishCategories.data ?? []).forEach((category, index) => {
      orderById.set(category.id, category.sortOrder ?? index);
    });
    return [...list].sort((a, b) => {
      const left = orderById.get(a.id) ?? a.sortOrder ?? 0;
      const right = orderById.get(b.id) ?? b.sortOrder ?? 0;
      if (left !== right) return left - right;
      return a.name.localeCompare(b.name);
    });
  }, [business, restaurant, dishCategories.data]);

  const allProducts = useMemo(() => {
    const embedded = business?.products ?? [];
    return embedded.length > 0 ? embedded : (fallbackProducts ?? []);
  }, [business?.products, fallbackProducts]);

  const searchedProducts = useMemo(() => {
    const q = query.trim().toLowerCase();
    const matched = !q
      ? allProducts
      : allProducts.filter((p) => p.name.toLowerCase().includes(q));
    if (!restaurant) return matched;
    const rank = new Map(categories.map((category, index) => [category.id, index]));
    return matched
      .map((product, index) => ({ product, index }))
      .sort((a, b) => {
        const left = rank.get(productMenuCategoryId(a.product, true) ?? '') ?? 1000000;
        const right = rank.get(productMenuCategoryId(b.product, true) ?? '') ?? 1000000;
        if (left !== right) return left - right;
        return a.index - b.index;
      })
      .map((row) => row.product);
  }, [allProducts, query, restaurant, categories]);

  const filteredProducts = useMemo(() => {
    if (activeCategoryId === 'all') return searchedProducts;
    return searchedProducts.filter(
      (p) => productMenuCategoryId(p, restaurant) === activeCategoryId,
    );
  }, [searchedProducts, activeCategoryId, restaurant]);

  const menuSections = useMemo(() => {
    if (activeCategoryId !== 'all') return null;
    return categories
      .map((category) => ({
        category,
        products: searchedProducts.filter(
          (product) => productMenuCategoryId(product, restaurant) === category.id,
        ),
      }))
      .filter((section) => section.products.length > 0);
  }, [activeCategoryId, searchedProducts, categories, restaurant]);

  if (isLoading) {
    return (
      <div className="mx-auto max-w-lg bg-background pb-24">
        <Skeleton className="h-[210px] w-full rounded-none" />
        <Skeleton className="mx-3 -mt-8 h-28 rounded-[22px]" />
        <div className="mt-6 grid grid-cols-2 gap-3 px-3">
          {[1, 2, 3, 4].map((i) => (
            <Skeleton key={i} className="aspect-square rounded-[18px]" />
          ))}
        </div>
      </div>
    );
  }

  if (!business) {
    return (
      <main className="mx-auto max-w-lg p-4">
        <p className="text-zinc-500">{uz.restaurantNotFound}</p>
        {isError && (
          <button
            type="button"
            className="mt-3 text-sm font-semibold text-brand-600"
            onClick={() => refetch()}
          >
            {uz.retry}
          </button>
        )}
      </main>
    );
  }

  const closed = business.isOpen === false;

  return (
    <div className="mx-auto min-h-screen max-w-lg bg-background pb-24">
      <RestaurantMenuHeader
        businessId={business.id}
        title={business.name}
        logoUrl={business.logoUrl}
        coverUrl={business.coverUrl}
        backHref={backHref}
        isOpen={business.isOpen}
        closesAt={business.closesAt}
        closingSoon={business.closingSoon}
        deliveryMinutes={business.deliveryMinutes}
        minOrderAmount={business.minOrderAmount}
        searchOpen={searchOpen}
        searchValue={query}
        onSearchToggle={() =>
          setSearchOpen((v) => {
            if (v) setQuery('');
            return !v;
          })
        }
        onSearchChange={setQuery}
      />

      <div className="px-3 pt-3">
        {restaurantBanners.length > 0 ? (
          <div className="mb-3 h-36">
            <BannerSlotCarousel banners={restaurantBanners} tall />
          </div>
        ) : null}

        <RestaurantCategoryTabs
          categories={categories}
          activeId={activeCategoryId}
          onChange={setActiveCategoryId}
        />

        {filteredProducts.length === 0 ? (
          <EmptyState
            icon={Package}
            title={uz.menuEmpty}
            description={uz.menuEmptyHint}
            className="mt-8"
          />
        ) : menuSections ? (
          <div className="space-y-6 pb-4">
            {menuSections.map((section) => (
              <section key={section.category.id}>
                <h2 className="mb-3 text-[18px] font-extrabold tracking-tight text-zinc-900">
                  {section.category.name}
                </h2>
                <div className="grid grid-cols-2 gap-x-3 gap-y-3">
                  {section.products.map((p) => (
                    <ProductCard
                      key={p.id}
                      product={p}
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
            {filteredProducts.map((p) => (
              <ProductCard
                key={p.id}
                product={p}
                restaurantId={business.id}
                restaurantName={business.name}
                disabled={closed}
              />
            ))}
          </div>
        )}
      </div>

      {cartCount > 0 && (
        <button
          type="button"
          className="fixed bottom-[calc(5rem+env(safe-area-inset-bottom,0px))] left-1/2 z-30 flex -translate-x-1/2 items-center justify-center gap-2 rounded-full bg-brand-600 px-8 py-3.5 text-base font-bold text-white shadow-[0_8px_24px_rgba(0,0,0,0.2)] active:scale-[0.98]"
          onClick={() => router.push('/cart')}
        >
          <ShoppingCart size={20} /> {uz.cartFab(cartCount)}
        </button>
      )}
    </div>
  );
}
