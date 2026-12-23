'use client';

import { useState } from 'react';
import { Store, UtensilsCrossed } from 'lucide-react';
import { clsx } from 'clsx';
import { Button } from '@/components/ui/button';
import { EmptyState } from '@/components/ui/empty-state';
import { HomeCenterHeader } from '@/components/home/home-center-header';
import { HomePromoBanners } from '@/components/home/home-promo-banners';
import { HomePartnerCarousel } from '@/components/home/home-partner-carousel';
import { HomeRestaurantsCarousel } from '@/components/home/home-restaurants-carousel';
import {
  HomeServiceGrid,
  findHomeType,
  homeFlowerType,
} from '@/components/home/home-service-grid';
import { restaurantCategoryName, restaurantServiceSlug, useBusinessTypes } from '@/hooks/use-business-types';
import { isServiceClosed, useCityServices } from '@/hooks/use-city-services';
import {
  useHomeBanners,
  useHomeRestaurants,
  useHomeStores,
  type HomeRestaurant,
} from '@/hooks/use-home-data';
import { uz } from '@/lib/uz';

export default function HomePage() {
  const typesQuery = useBusinessTypes();
  const servicesQuery = useCityServices();
  const restaurantTitle = restaurantCategoryName(typesQuery.data) ?? uz.restaurants;
  const restaurantClosed = isServiceClosed(
    servicesQuery.data,
    restaurantServiceSlug(typesQuery.data),
  );
  const flowerType = homeFlowerType(typesQuery.data ?? []);
  const flowerSlug = flowerType?.slug ?? 'flowers';
  const flowerClosed = isServiceClosed(servicesQuery.data, flowerSlug);
  const localType = findHomeType(typesQuery.data ?? [], ['local']);
  const localSlug = localType?.slug ?? 'local';
  const localClosed = isServiceClosed(servicesQuery.data, localSlug);

  const bannersQuery = useHomeBanners();
  const restaurantsQuery = useHomeRestaurants();
  const flowersQuery = useHomeStores(flowerSlug);
  const localQuery = useHomeStores(localSlug);

  const restaurants = restaurantsQuery.data?.data ?? [];
  const restaurantsTotal =
    restaurantsQuery.data?.meta?.total ?? restaurants.length;
  const flowers = flowersQuery.data ?? [];
  const localShops: HomeRestaurant[] = (localQuery.data ?? []).map((shop) => ({
    id: shop.id,
    name: shop.name,
    slug: shop.slug,
    logoUrl: shop.logoUrl,
    coverUrl: shop.coverUrl,
    coverPositionX: shop.coverPositionX,
    coverPositionY: shop.coverPositionY,
    coverScale: shop.coverScale,
    deliveryMinutes: shop.deliveryMinutes ?? undefined,
    avgPrepMinutes: shop.avgPrepMinutes ?? undefined,
    minOrderAmount: shop.minOrderAmount,
  }));
  const hasRestaurantError = restaurantsQuery.isError;
  const showRestaurantEmpty =
    !restaurantsQuery.isLoading &&
    !hasRestaurantError &&
    restaurants.length === 0;
  const [cityOpen, setCityOpen] = useState(false);

  return (
    <main className="customer-page relative mx-auto min-h-screen max-w-lg bg-background">
      <div
        className={clsx(
          'fixed inset-x-0 top-0 mx-auto max-w-lg px-4',
          cityOpen ? 'z-40' : 'z-10',
        )}
      >
        <HomeCenterHeader onCityOpenChange={setCityOpen} />
      </div>

      <div className="pointer-events-none h-[calc(env(safe-area-inset-top,0px)+58px)]" />

      <section className="relative z-20 min-h-screen rounded-t-[32px] bg-white px-4 pb-[calc(5.75rem+env(safe-area-inset-bottom,0px))] pt-4">
        <HomeServiceGrid />

        <HomePromoBanners
          banners={bannersQuery.data ?? []}
          isLoading={bannersQuery.isLoading}
        />

        {!restaurantClosed ? (
        <HomeRestaurantsCarousel
          restaurants={restaurants}
          isLoading={restaurantsQuery.isLoading}
          total={restaurantsTotal}
          title={restaurantTitle}
        />
        ) : null}

        {!localClosed ? (
          <HomeRestaurantsCarousel
            restaurants={localShops}
            isLoading={localQuery.isLoading}
            total={localShops.length}
            title={localType?.name?.trim() || uz.homeMoreServices}
            seeAllHref={`/stores/${localSlug}`}
            itemHref={(shop) => `/shops/${encodeURIComponent(shop.slug)}`}
          />
        ) : null}

        {!flowerClosed ? (
          <HomePartnerCarousel
            title={flowerType?.name?.trim() || uz.homeServiceFlowers}
            seeAllHref={`/stores/${flowerSlug}`}
            partners={flowers}
            isLoading={flowersQuery.isLoading}
          />
        ) : null}

        {hasRestaurantError && (
          <div className="mt-4">
            <EmptyState
              icon={Store}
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
          </div>
        )}

        {showRestaurantEmpty && (
          <div className="mt-4">
            <EmptyState
              icon={UtensilsCrossed}
              title={uz.restaurantsComingSoon}
              description={uz.restaurantsEmptyHint}
            />
          </div>
        )}
      </section>
    </main>
  );
}
