import { api } from '@/lib/api';

export type FavoriteItem = {
  id: string;
  productId: string | null;
  businessId: string;
  product: {
    id: string;
    name: string;
    price: string;
    comparePrice?: string | null;
    saleUnit?: string | null;
    description?: string | null;
    imageUrl?: string | null;
    isAvailable?: boolean;
  } | null;
  business: {
    id: string;
    name: string;
    slug: string;
    kind: 'RESTAURANT' | 'STORE';
  };
};

export function listFavorites(token: string) {
  return api<{ items: FavoriteItem[] }>('/customers/me/favorites', { token });
}

export function addFavorite(
  token: string,
  body: { productId?: string; businessId: string },
) {
  return api('/customers/me/favorites', {
    method: 'POST',
    token,
    body: JSON.stringify(body),
  });
}

export function removeFavorite(token: string, productId: string) {
  return api(`/customers/me/favorites/${productId}`, {
    method: 'DELETE',
    token,
  });
}

export function removePlaceFavorite(token: string, businessId: string) {
  return api(`/customers/me/favorites/place/${businessId}`, {
    method: 'DELETE',
    token,
  });
}
