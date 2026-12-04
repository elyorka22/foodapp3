'use client';

import { useQuery } from '@tanstack/react-query';
import { fetchBusinessTypes, type BusinessType } from '@/lib/api/business';

export type { BusinessType };

export function useBusinessTypes() {
  return useQuery({
    queryKey: ['business-types'],
    queryFn: fetchBusinessTypes,
    staleTime: 60_000,
  });
}

function sameSlug(type: BusinessType, slug: string) {
  return (type.slug ?? '').toLowerCase() === slug.toLowerCase();
}

/** Name shown on the home tile for this category. */
export function businessTypeName(
  types: BusinessType[] | undefined,
  slug: string | null | undefined,
): string | null {
  const key = slug?.trim();
  if (!key || !types?.length) return null;
  const found = types.find((type) => sameSlug(type, key));
  const name = found?.name?.trim();
  return name || null;
}

/** Slug of the ready-food service, used for the city on/off switch. */
export function restaurantServiceSlug(types: BusinessType[] | undefined): string | null {
  const found = types?.find(
    (type) =>
      type.menuMode === 'GLOBAL_DISH' ||
      (type.slug ?? '').toLowerCase() === 'restaurant',
  );
  const slug = found?.slug?.trim();
  return slug || null;
}

/** Ready-food category (was the restaurants tile). */
export function restaurantCategoryName(types: BusinessType[] | undefined): string | null {
  const found = types?.find(
    (type) =>
      type.menuMode === 'GLOBAL_DISH' ||
      (type.slug ?? '').toLowerCase() === 'restaurant',
  );
  const name = found?.name?.trim();
  return name || null;
}

/** Marketplace store types (excludes restaurant). */
export function useStoreBusinessTypes() {
  const query = useBusinessTypes();
  const types = (query.data ?? []).filter(
    (t) => (t.slug ?? '').toLowerCase() !== 'restaurant',
  );
  return { ...query, data: types };
}
