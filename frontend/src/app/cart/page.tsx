'use client';

import Link from 'next/link';
import { useCartStore } from '@/store/cart';
import { useCheckoutStore } from '@/store/checkout';
import { EmptyState } from '@/components/ui/empty-state';
import { CheckoutProductCard } from '@/components/checkout/checkout-product-card';
import { CheckoutDualActionBar } from '@/components/checkout/checkout-dual-action-bar';
import { CheckoutHeader } from '@/components/checkout/checkout-header';
import { ActiveOrderDetails } from '@/components/orders/active-order-banner';
import { checkoutMainClass } from '@/lib/checkout-layout';
import { formatSum } from '@/lib/format-sum';
import { uz } from '@/lib/uz';
import { useCheckoutFlow } from '@/hooks/use-checkout-flow';
import { useActiveOrder } from '@/hooks/use-active-order';

export default function CartPage() {
  const { items, total, addItem, decrementItem, removeItem } = useCartStore();
  const comment = useCheckoutStore((s) => s.comment);
  const setComment = useCheckoutStore((s) => s.setComment);
  const { clearAll, goToDetails } = useCheckoutFlow();
  const { isActive: hasActiveOrder } = useActiveOrder();

  const itemCount = items.reduce((sum, item) => sum + item.quantity, 0);

  if (!items.length) {
    return (
      <main className={checkoutMainClass}>
        <CheckoutHeader title={uz.cartTitle} />
        <div className="mt-6 space-y-4">
          <ActiveOrderDetails />
          {!hasActiveOrder ? (
            <EmptyState
              mood="pouty"
              title={uz.cartEmpty}
              description={uz.noOrdersHint}
              action={
                <Link
                  href="/"
                  className="inline-flex min-h-11 items-center justify-center rounded-2xl bg-primary px-5 text-[15px] font-semibold text-white shadow-button-primary transition active:scale-[0.98]"
                >
                  {uz.browseRestaurants}
                </Link>
              }
            />
          ) : null}
        </div>
      </main>
    );
  }

  return (
    <>
      <main className={checkoutMainClass}>
        <CheckoutHeader title={uz.cartTitle} subtitle={uz.checkoutItemCount(itemCount)} />

        <div className="mt-6 space-y-4">
          <ActiveOrderDetails />

          {items.map((item) => (
            <CheckoutProductCard
              key={`${item.productId}:${item.sizeId ?? ''}`}
              item={item}
              onIncrement={() =>
                addItem(
                  {
                    productId: item.productId,
                    sizeId: item.sizeId,
                    name: item.name,
                    price: item.price,
                    restaurantId: item.restaurantId,
                    imageUrl: item.imageUrl,
                    restaurantName: item.restaurantName,
                  },
                  1,
                )
              }
              onDecrement={() => decrementItem(item.productId, item.sizeId)}
              onRemove={() => removeItem(item.productId, item.sizeId)}
            />
          ))}

          <div className="rounded-[22px] bg-white p-4 shadow-[0_8px_32px_rgba(15,23,42,0.06)]">
            <div className="flex items-center justify-between text-[15px]">
              <span className="font-medium text-zinc-600">{uz.subtotal}</span>
              <span className="text-[20px] font-bold text-zinc-900">{formatSum(total())}</span>
            </div>
          </div>

          <textarea
            value={comment}
            rows={3}
            maxLength={500}
            placeholder={uz.commentOptional}
            onChange={(event) => setComment(event.target.value)}
            className="w-full rounded-[22px] border border-zinc-200 bg-white px-4 py-3 text-[15px] text-zinc-900 outline-none focus:border-zinc-400"
          />
        </div>
      </main>

      <CheckoutDualActionBar
        onSecondary={clearAll}
        onPrimary={goToDetails}
        primaryLabel={uz.checkoutPlaceOrder}
      />
    </>
  );
}
