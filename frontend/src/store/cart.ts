import { create } from 'zustand';
import { persist } from 'zustand/middleware';

export type CartItem = {
  productId: string;
  sizeId?: string | null;
  name: string;
  price: number;
  quantity: number;
  restaurantId: string;
  imageUrl?: string | null;
  restaurantName?: string | null;
};

function sameLine(
  item: { productId: string; sizeId?: string | null },
  productId: string,
  sizeId?: string | null,
) {
  return item.productId === productId && (item.sizeId ?? '') === (sizeId ?? '');
}

type CartState = {
  restaurantId: string | null;
  items: CartItem[];
  addItem: (item: Omit<CartItem, 'quantity'>, qty?: number) => void;
  decrementItem: (productId: string, sizeId?: string | null) => void;
  removeItem: (productId: string, sizeId?: string | null) => void;
  clear: () => void;
  total: () => number;
};

export const useCartStore = create<CartState>()(
  persist(
    (set, get) => ({
      restaurantId: null,
      items: [],
      addItem: (item, qty = 1) => {
        const state = get();
        if (state.restaurantId && state.restaurantId !== item.restaurantId && state.items.length > 0) {
          return;
        }
        const existing = state.items.find((i) => sameLine(i, item.productId, item.sizeId));
        if (existing) {
          set({
            items: state.items.map((i) =>
              sameLine(i, item.productId, item.sizeId) ? { ...i, quantity: i.quantity + qty } : i,
            ),
          });
        } else {
          set({ restaurantId: item.restaurantId, items: [...state.items, { ...item, quantity: qty }] });
        }
      },
      decrementItem: (productId, sizeId) => {
        const state = get();
        const existing = state.items.find((i) => sameLine(i, productId, sizeId));
        if (!existing) return;
        if (existing.quantity <= 1) {
          const items = state.items.filter((i) => !sameLine(i, productId, sizeId));
          set({ items, restaurantId: items.length ? state.restaurantId : null });
          return;
        }
        set({
          items: state.items.map((i) =>
            sameLine(i, productId, sizeId) ? { ...i, quantity: i.quantity - 1 } : i,
          ),
        });
      },
      removeItem: (productId, sizeId) => {
        const items = get().items.filter((i) => !sameLine(i, productId, sizeId));
        set({ items, restaurantId: items.length ? get().restaurantId : null });
      },
      clear: () => set({ items: [], restaurantId: null }),
      total: () => get().items.reduce((s, i) => s + i.price * i.quantity, 0),
    }),
    { name: 'food-cart' },
  ),
);

export function addToCart(item: Omit<CartItem, 'quantity'>, qty = 1) {
  const cart = useCartStore.getState();
  if (
    cart.restaurantId &&
    cart.restaurantId !== item.restaurantId &&
    cart.items.length > 0
  ) {
    const ok = window.confirm(
      "Savatda boshqa joydan taomlar bor. Yangi joy qo'shilsa, eski savat o'chadi.",
    );
    if (!ok) return;
    cart.clear();
  }
  cart.addItem(item, qty);
}
