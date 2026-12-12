'use client';

import { useCallback, useEffect, useMemo, useState } from 'react';
import { getSelectedCityName, getSelectedCitySlug, setSelectedCitySlug } from '@/lib/city-selection';
import { useCities, type City } from '@/hooks/use-cities';

function pickDefaultCity(cities: City[]): City | null {
  if (!cities.length) return null;
  const stored = getSelectedCitySlug();
  if (stored) {
    const match = cities.find((c) => c.slug === stored);
    if (match) return match;
  }
  return cities.find((c) => c.isDefault) ?? cities[0];
}

export function useSelectedCity() {
  const citiesQuery = useCities();
  const cities = citiesQuery.data ?? [];
  // Read stored city on first paint so restaurant list is not blocked on /cities
  const [selectedSlug, setSelectedSlugState] = useState<string | null>(() =>
    getSelectedCitySlug(),
  );

  useEffect(() => {
    if (!cities.length) return;
    const initial = pickDefaultCity(cities);
    if (initial) {
      setSelectedSlugState(initial.slug);
      setSelectedCitySlug(initial.slug, initial.name);
    }
  }, [cities]);

  const selectedCity = useMemo(() => {
    const slug = selectedSlug ?? getSelectedCitySlug();
    if (cities.length) {
      if (slug) {
        const match = cities.find((c) => c.slug === slug);
        if (match) return match;
      }
      return pickDefaultCity(cities);
    }
    const savedName = getSelectedCityName();
    if (slug && savedName) {
      return { id: '', name: savedName, slug, isDefault: false, sortOrder: 0 };
    }
    return null;
  }, [cities, selectedSlug]);

  const selectCity = useCallback((city: City) => {
    setSelectedCitySlug(city.slug, city.name);
    setSelectedSlugState(city.slug);
  }, []);

  return {
    cities,
    selectedCity,
    selectCity,
    isLoading: citiesQuery.isLoading,
    isError: citiesQuery.isError,
    reloadCities: () => citiesQuery.refetch(),
  };
}
