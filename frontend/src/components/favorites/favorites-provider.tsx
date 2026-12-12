'use client';

import { createContext, useContext, useEffect, useMemo, useState } from 'react';
import {
  addFavorite,
  listFavorites,
  removeFavorite,
  removePlaceFavorite,
  type FavoriteItem,
} from '@/lib/favorites';
import { getCustomerToken } from '@/lib/customer';

type FavoritesValue = {
  items: FavoriteItem[];
  ids: Set<string>;
  placeIds: Set<string>;
  toggle: (productId: string, businessId: string) => Promise<void>;
  togglePlace: (businessId: string) => Promise<void>;
};

const FavoritesContext = createContext<FavoritesValue | null>(null);

export function FavoritesProvider({ children }: { children: React.ReactNode }) {
  const [items, setItems] = useState<FavoriteItem[]>([]);

  useEffect(() => {
    let cancelled = false;

    const load = () => {
      const token = getCustomerToken();
      if (!token) {
        setItems([]);
        return;
      }
      listFavorites(token)
        .then((res) => {
          if (!cancelled) setItems(res.items);
        })
        .catch(() => {
          if (!cancelled) setItems([]);
        });
    };

    load();
    window.addEventListener('customer-auth', load);
    window.addEventListener('focus', load);
    return () => {
      cancelled = true;
      window.removeEventListener('customer-auth', load);
      window.removeEventListener('focus', load);
    };
  }, []);

  const value = useMemo<FavoritesValue>(() => {
    return {
      items,
      ids: new Set(items.map((item) => item.productId).filter((id): id is string => Boolean(id))),
      placeIds: new Set(items.filter((item) => !item.productId).map((item) => item.businessId)),
      toggle: async (productId, businessId) => {
        const token = getCustomerToken();
        if (!token) {
          window.location.href = '/profile';
          return;
        }
        const exists = items.some((item) => item.productId === productId);
        if (exists) {
          setItems((current) => current.filter((item) => item.productId !== productId));
          try {
            await removeFavorite(token, productId);
          } catch {
            const fresh = await listFavorites(token);
            setItems(fresh.items);
          }
          return;
        }
        await addFavorite(token, { productId, businessId });
        const fresh = await listFavorites(token);
        setItems(fresh.items);
      },
      togglePlace: async (businessId) => {
        const token = getCustomerToken();
        if (!token) {
          window.location.href = '/profile';
          return;
        }
        const exists = items.some((item) => !item.productId && item.businessId === businessId);
        if (exists) {
          setItems((current) =>
            current.filter((item) => item.productId || item.businessId !== businessId),
          );
          try {
            await removePlaceFavorite(token, businessId);
          } catch {
            const fresh = await listFavorites(token);
            setItems(fresh.items);
          }
          return;
        }
        await addFavorite(token, { businessId });
        const fresh = await listFavorites(token);
        setItems(fresh.items);
      },
    };
  }, [items]);

  return <FavoritesContext.Provider value={value}>{children}</FavoritesContext.Provider>;
}

export function useFavorites() {
  return useContext(FavoritesContext);
}
