'use client';

import { useQuery } from '@tanstack/react-query';
import { api } from '@/lib/api';
import { useSelectedCity } from '@/hooks/use-selected-city';

export type CityServiceAccess = {
  businessTypeId: string;
  name: string;
  slug: string;
  isEnabled: boolean;
};

export function useCityServices() {
  const { selectedCity } = useSelectedCity();
  const cityId = selectedCity?.id ?? null;
  return useQuery({
    queryKey: ['city-services', cityId],
    queryFn: () => api<CityServiceAccess[]>(`/cities/${cityId}/services`),
    enabled: Boolean(cityId),
    staleTime: 30_000,
  });
}

/** True when control switched this service off in the selected city. */
export function isServiceClosed(
  services: CityServiceAccess[] | undefined,
  slug: string | null | undefined,
): boolean {
  const key = slug?.trim().toLowerCase();
  if (!key || !services) return false;
  const row = services.find((item) => item.slug.toLowerCase() === key);
  if (!row) return false;
  return row.isEnabled === false;
}
