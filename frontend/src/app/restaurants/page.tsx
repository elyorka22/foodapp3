'use client';

import { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import {
  ArrowUp,
  ChevronLeft,
  Search,
  UtensilsCrossed,
} from 'lucide-react';
import { clsx } from 'clsx';
import { Button } from '@/components/ui/button';
import { EmptyState } from '@/components/ui/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { RestaurantListCard } from '@/components/restaurants/restaurant-list-card';
import { restaurantCategoryName, restaurantServiceSlug, useBusinessTypes } from '@/hooks/use-business-types';
import { isServiceClosed, useCityServices } from '@/hooks/use-city-services';
import { ServiceClosedPage } from '@/components/home/service-unavailable-dialog';
import { useDishCategories } from '@/hooks/use-dish-categories';
import { useDishSearch, useHomeBanners, useHomeRestaurants } from '@/hooks/use-home-data';
import { DishSearchCard } from '@/components/restaurants/dish-search-card';
import { CoverFramedImage } from '@/components/ui/cover-framed-image';
import { resolveImageUrl } from '@/lib/image-url';
import { uz } from '@/lib/uz';

export default function RestaurantsPage() {
  const typesQuery = useBusinessTypes();
  const servicesQuery = useCityServices();
  const pageTitle = restaurantCategoryName(typesQuery.data) ?? uz.restaurants;
  const serviceClosed = isServiceClosed(
    servicesQuery.data,
    restaurantServiceSlug(typesQuery.data),
  );
  const categoriesQuery = useDishCategories();
  const bannersQuery = useHomeBanners();
  const [activeCategory, setActiveCategory] = useState<string | null>(null);
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [deferredSearch, setDeferredSearch] = useState('');

  useEffect(() => {
    const trimmed = query.trim();
    if (trimmed.length < 2) {
      setDeferredSearch('');
      return;
    }
    const timer = window.setTimeout(() => setDeferredSearch(trimmed), 300);
    return () => window.clearTimeout(timer);
  }, [query]);

  const searching = deferredSearch.length > 0;
  const restaurantsQuery = useHomeRestaurants();
  const dishSearch = useDishSearch(searching ? deferredSearch : null);
  const restaurants = restaurantsQuery.data?.data ?? [];
  const categories = (categoriesQuery.data ?? []).filter((c) => c.isActive !== false);

  const promoBanners = useMemo(
    () =>
      (bannersQuery.data ?? [])
        .filter((b) => b.placement === 'DISH_PICKS')
        .filter((b) => Boolean(resolveImageUrl(b.imageUrl)))
        .slice()
        .sort((a, b) => (a.sortOrder ?? 0) - (b.sortOrder ?? 0))
        .slice(0, 8),
    [bannersQuery.data],
  );

  const filtered = useMemo(() => {
    let list = restaurants.slice();
    if (activeCategory) {
      list = list.filter((r) =>
        (r.categories ?? r.productCategories ?? []).some(
          (c) => c.slug === activeCategory || c.id === activeCategory,
        ),
      );
      // If API does not attach categories to list items, keep full list
      // rather than showing empty after a cuisine tap.
      if (list.length === 0 && restaurants.every((r) => !(r.categories ?? r.productCategories)?.length)) {
        list = restaurants.slice();
      }
    }
    return list;
  }, [restaurants, activeCategory]);

  const scrollTop = () => {
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };
  if (serviceClosed) return <ServiceClosedPage />;

  return (
    <main className="customer-page mx-auto min-h-screen max-w-lg bg-background pb-24">
      <header className="sticky top-0 z-30 bg-background/95 px-4 pb-2 pt-[calc(env(safe-area-inset-top,0px)+8px)] backdrop-blur-md">
        <div className="flex items-center gap-2">
          <Link
            href="/"
            className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full active:bg-zinc-100"
            aria-label={uz.back}
          >
            <ChevronLeft size={24} strokeWidth={2} />
          </Link>
          <h1 className="min-w-0 flex-1 truncate text-[20px] font-extrabold tracking-tight text-zinc-900">
            {pageTitle}
          </h1>
          <button
            type="button"
            onClick={() => setSearchOpen((v) => !v)}
            className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full active:bg-zinc-100"
            aria-label={uz.searchAria}
          >
            <Search size={22} strokeWidth={2} />
          </button>
        </div>

        {searchOpen ? (
          <label className="mt-2 flex h-11 items-center gap-2 rounded-2xl bg-zinc-100 px-3">
            <Search size={18} className="shrink-0 text-zinc-400" aria-hidden />
            <input
              autoFocus
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder={uz.searchDishes}
              className="min-w-0 flex-1 bg-transparent text-[15px] outline-none placeholder:text-zinc-400"
            />
          </label>
        ) : null}
      </header>

      {/* Cuisine circles */}
      {!searching && categories.length > 0 ? (
        <div className="mt-2 flex gap-3 overflow-x-auto px-4 pb-1 scrollbar-hide">
          {categories.map((cat) => {
            const active = activeCategory === cat.slug;
            const img = resolveImageUrl(cat.imageUrl);
            return (
              <button
                key={cat.id}
                type="button"
                onClick={() =>
                  setActiveCategory((prev) => (prev === cat.slug ? null : cat.slug))
                }
                className="flex w-[5.25rem] shrink-0 flex-col items-center gap-1.5 active:scale-[0.97]"
              >
                <span
                  className={clsx(
                    'relative flex h-[68px] w-[68px] items-center justify-center overflow-hidden rounded-full bg-transparent',
                    active && 'ring-2 ring-brand-600 ring-offset-2',
                  )}
                >
                  {img ? (
                    <CoverFramedImage
                      src={img}
                      alt=""
                      imageScale={cat.imageScale}
                      imagePositionX={cat.imagePositionX}
                      imagePositionY={cat.imagePositionY}
                      sizes="68px"
                    />
                  ) : (
                    <span className="text-lg font-black text-zinc-500">
                      {cat.name.charAt(0)}
                    </span>
                  )}
                </span>
                <span className="line-clamp-2 text-center text-[13px] font-extrabold leading-tight text-zinc-900">
                  {cat.name}
                </span>
              </button>
            );
          })}
        </div>
      ) : null}

      {/* Promo collections */}
      {!searching && promoBanners.length > 0 ? (
        <section className="mt-5">
          <h2 className="mb-3 px-4 text-[18px] font-extrabold tracking-tight text-zinc-900">
            {uz.discountsAndPicks}
          </h2>
          <div className="flex gap-2.5 overflow-x-auto px-4 pb-1 scrollbar-hide">
            {promoBanners.map((banner) => {
              const src = resolveImageUrl(banner.imageUrl)!;
              const href = banner.linkUrl?.trim() || '';
              const cardClass =
                'relative h-[170px] w-[17rem] shrink-0 overflow-hidden rounded-[18px] bg-zinc-200';
              const card = (
                <>
                  <CoverFramedImage
                    src={src}
                    alt={banner.title || ''}
                    imageScale={banner.imageScale}
                    imagePositionX={banner.imagePositionX}
                    imagePositionY={banner.imagePositionY}
                    sizes="272px"
                  />
                  <div className="absolute inset-0 bg-gradient-to-t from-black/55 via-transparent to-transparent" />
                  {banner.title?.trim() ? (
                    <p className="absolute bottom-2 left-2 right-2 line-clamp-2 text-[12px] font-bold leading-snug text-white">
                      {banner.title}
                    </p>
                  ) : null}
                </>
              );
              if (!href) {
                return (
                  <div key={banner.id} className={cardClass}>
                    {card}
                  </div>
                );
              }
              return (
                <Link key={banner.id} href={href} className={`${cardClass} active:scale-[0.98]`}>
                  {card}
                </Link>
              );
            })}
          </div>
        </section>
      ) : null}

      <section className={searching ? 'mt-4 px-4' : 'mt-4 space-y-3 px-4'}>
        {searching ? (
          <>
            {dishSearch.isLoading && (
              <div className="grid grid-cols-2 gap-3">
                {[1, 2, 3, 4].map((i) => (
                  <Skeleton key={i} className="aspect-square rounded-[18px] shadow-none" />
                ))}
              </div>
            )}
            {dishSearch.isError && (
              <EmptyState
                icon={UtensilsCrossed}
                title={uz.searchNoResults}
                description={
                  dishSearch.error instanceof Error ? dishSearch.error.message : uz.checkConnection
                }
                action={
                  <Button type="button" size="sm" onClick={() => dishSearch.refetch()}>
                    {uz.retry}
                  </Button>
                }
              />
            )}
            {!dishSearch.isLoading && !dishSearch.isError && (dishSearch.data?.data.length ?? 0) === 0 && (
              <EmptyState icon={UtensilsCrossed} title={uz.searchNoResults} />
            )}
            {!dishSearch.isLoading && !dishSearch.isError && (
              <div className="grid grid-cols-2 gap-x-3 gap-y-3 pb-4">
                {(dishSearch.data?.data ?? []).map((dish) => (
                  <DishSearchCard key={dish.id} dish={dish} />
                ))}
              </div>
            )}
          </>
        ) : null}
        {!searching && restaurantsQuery.isLoading &&
          [1, 2, 3].map((i) => (
            <div key={i} className="flex items-center gap-3">
              <Skeleton className="h-[95px] w-[150px] shrink-0 rounded-2xl shadow-none" />
              <div className="flex-1 space-y-2 pt-1">
                <Skeleton className="h-4 w-40 shadow-none" />
                <Skeleton className="h-3 w-56 shadow-none" />
              </div>
            </div>
          ))}

        {!searching && restaurantsQuery.isError && (
          <EmptyState
            icon={UtensilsCrossed}
            title={uz.restaurantsLoadError}
            description={
              restaurantsQuery.error instanceof Error
                ? restaurantsQuery.error.message
                : uz.checkConnection
            }
            action={
              <Button type="button" size="sm" onClick={() => restaurantsQuery.refetch()}>
                {uz.retry}
              </Button>
            }
          />
        )}

        {!searching &&
          !restaurantsQuery.isLoading &&
          !restaurantsQuery.isError &&
          filtered.map((r) => (
            <RestaurantListCard key={r.id} restaurant={r} />
          ))}

        {!searching &&
          !restaurantsQuery.isLoading &&
          !restaurantsQuery.isError &&
          filtered.length === 0 && (
            <EmptyState
              icon={UtensilsCrossed}
              title={uz.restaurantsComingSoon}
              description={uz.restaurantsEmptyHint}
            />
          )}
      </section>

      <button
        type="button"
        onClick={scrollTop}
        className="fixed bottom-[calc(5.5rem+env(safe-area-inset-bottom,0px))] right-4 z-30 flex h-11 w-11 items-center justify-center rounded-full bg-white text-zinc-800 shadow-[0_6px_20px_rgba(15,23,42,0.15)] active:scale-95"
        aria-label={uz.scrollToTop}
      >
        <ArrowUp size={20} strokeWidth={2.25} />
      </button>
    </main>
  );
}
