'use client';

import { useQuery } from '@tanstack/react-query';
import { api } from '@/lib/api';
import type { ShopBusiness } from '@/hooks/use-shops-data';
import { filterStoreBusinesses } from '@/lib/business-kind';
import { unwrapList } from '@/lib/list-utils';
import type { HomePartnerCard } from '@/components/home/home-partner-carousel';
import { getSelectedCitySlug } from '@/lib/city-selection';
import { useSelectedCity } from '@/hooks/use-selected-city';

export type HomeCategory = { id: string; name: string; slug: string };

export type HomeRestaurant = {
  id: string;
  name: string;
  slug: string;
  description?: string | null;
  logoUrl?: string | null;
  coverUrl?: string | null;
  coverPositionX?: number;
  coverPositionY?: number;
  coverScale?: number;
  createdAt?: string;
  avgPrepMinutes?: number;
  deliveryMinutes?: number;
  averageRating?: number;
  reviewCount?: number;
  minOrderAmount?: string | number | null;
  categories?: HomeCategory[];
  productCategories?: HomeCategory[];
  branches?: { address?: string }[];
  isOpen?: boolean;
  closesAt?: string | null;
  closingSoon?: boolean;
  minutesUntilClose?: number | null;
};

export type HomeBanner = {
  id: string;
  title: string;
  description?: string | null;
  imageUrl: string;
  linkUrl?: string | null;
  placement?:
    | 'HERO'
    | 'PROMO'
    | 'HOME_MAIN'
    | 'HOME_SIDE_TOP'
    | 'HOME_SIDE_BOTTOM'
    | 'DISH_PICKS';
  restaurantId?: string | null;
  sortOrder?: number;
  imageScale?: number;
  imagePositionX?: number;
  imagePositionY?: number;
};

export function useHomeBanners() {
  const { selectedCity, isLoading: cityLoading } = useSelectedCity();
  const citySlug = selectedCity?.slug ?? getSelectedCitySlug();
  const path = citySlug ? `/banners?city=${encodeURIComponent(citySlug)}` : '/banners';
  return useQuery({
    queryKey: ['banners', 'active', citySlug ?? ''],
    queryFn: () => api<HomeBanner[]>(path),
    staleTime: 60_000,
    retry: 2,
    enabled: Boolean(citySlug) || !cityLoading,
  });
}

export function useHomeRestaurants(search?: string | null) {
  const { selectedCity, isLoading: cityLoading } = useSelectedCity();
  const citySlug = selectedCity?.slug ?? getSelectedCitySlug();
  const q = search?.trim() || undefined;
  return useQuery({
    queryKey: ['restaurants', 'home', citySlug, q ?? ''],
    queryFn: () => {
      const params = new URLSearchParams({ limit: '50', vertical: 'restaurant' });
      if (citySlug) params.set('city', citySlug);
      if (q) params.set('search', q);
      return api<{ data: HomeRestaurant[]; meta?: { total: number } }>(
        `/businesses?${params.toString()}`,
      );
    },
    staleTime: 30_000,
    retry: 2,
    // Start as soon as we know a city (localStorage or /cities), not after both
    enabled: Boolean(citySlug) || !cityLoading,
  });
}

/** Shops of one launch service (flowers, gift) for the home row under restaurants. */
export function useHomeStores(typeSlug: string) {
  const { selectedCity, isLoading: cityLoading } = useSelectedCity();
  const citySlug = selectedCity?.slug ?? getSelectedCitySlug();
  const type = typeSlug.trim().toLowerCase();
  return useQuery({
    queryKey: ['shops-businesses', 'home', type, citySlug],
    queryFn: async () => {
      const params = new URLSearchParams({
        limit: '20',
        vertical: 'store',
        type,
      });
      if (citySlug) params.set('city', citySlug);
      const res = await api<{ data: ShopBusiness[]; meta?: { total?: number } }>(
        `/businesses?${params.toString()}`,
      );
      return filterStoreBusinesses(unwrapList(res)).filter(
        (s) => (s.businessType?.slug ?? '').toLowerCase() === type,
      ) as HomePartnerCard[];
    },
    staleTime: 60_000,
    retry: 2,
    enabled: Boolean(type) && (Boolean(citySlug) || !cityLoading),
  });
}
