'use client';

import { useEffect } from 'react';
import Link from 'next/link';
import { CheckoutHeader } from '@/components/checkout/checkout-header';
import { EmptyState } from '@/components/ui/empty-state';
import { CheckoutPromoCard } from '@/components/checkout/checkout-promo-card';
import { CheckoutPhoneCard } from '@/components/checkout/checkout-phone-card';
import { CheckoutDeliveryCard } from '@/components/checkout/checkout-delivery-card';
import { CheckoutSummaryCard } from '@/components/checkout/checkout-summary-card';
import { CheckoutDualActionBar } from '@/components/checkout/checkout-dual-action-bar';
import { checkoutMainClass } from '@/lib/checkout-layout';
import { isValidUzPhone } from '@/lib/phone';
import { uz } from '@/lib/uz';
import { useCheckoutFlow } from '@/hooks/use-checkout-flow';

export default function CheckoutDetailsPage() {
  const {
    items,
    checkout,
    validatingPromo,
    error,
    clearAll,
    applyPromo,
    handlePhoneChange,
    requestDeliveryQuote,
    submitOrder,
    deliveryQuoted,
    deliveryCalculating,
    deliveryError,
    loading,
    subtotal,
    ensureLoggedInCustomer,
  } = useCheckoutFlow();

  useEffect(() => {
    ensureLoggedInCustomer();
  }, [ensureLoggedInCustomer]);

  useEffect(() => {
    if (checkout.fulfillment === 'pickup') {
      checkout.setFulfillment('delivery');
    }
  }, [checkout.fulfillment, checkout.setFulfillment]);

  if (!items.length) {
    return (
      <main className={checkoutMainClass}>
        <div className="mt-8">
          <EmptyState
            mood="pouty"
            title={uz.cartEmpty}
            action={
              <Link href="/" className="text-[15px] font-semibold text-zinc-900">
                {uz.browseRestaurants}
              </Link>
            }
          />
        </div>
      </main>
    );
  }

  return (
    <>
      <main className={checkoutMainClass}>
        <CheckoutHeader
          title={uz.checkoutStepDetails}
          subtitle={uz.checkoutTitle}
          backHref="/cart"
        />

        <div className="mt-6 space-y-4">
          <CheckoutPromoCard
            promoCode={checkout.promoCode}
            onPromoCodeChange={checkout.setPromoCode}
            onApply={applyPromo}
            validating={validatingPromo}
            message={checkout.promoMessage}
            defaultOpen
          />

          <CheckoutPhoneCard phone={checkout.phone} onPhoneChange={handlePhoneChange} />

          <CheckoutDeliveryCard
            value={checkout.deliveryLocation}
            calculating={deliveryCalculating}
            quoted={deliveryQuoted}
            deliveryFee={checkout.deliveryFee}
            billableDistanceKm={checkout.billableDistanceKm}
            deliveryError={deliveryError}
            onRecalculate={requestDeliveryQuote}
          />

          {deliveryQuoted ? (
            <CheckoutSummaryCard
              subtotal={subtotal}
              deliveryFee={checkout.freeDelivery ? 0 : checkout.deliveryFee}
              promoDiscount={
                checkout.promoDiscount > 0 ? checkout.promoDiscount : checkout.offerDiscount
              }
            />
          ) : null}

          {error ? (
            <p className="rounded-2xl bg-red-50 px-4 py-3 text-[13px] font-medium text-red-600">
              {error}
            </p>
          ) : null}
        </div>
      </main>

      <CheckoutDualActionBar
        onSecondary={clearAll}
        onPrimary={deliveryQuoted ? submitOrder : requestDeliveryQuote}
        primaryLabel={
          deliveryQuoted ? uz.checkout : uz.calculateDeliveryPrice
        }
        primaryDisabled={!isValidUzPhone(checkout.phone) || deliveryCalculating}
        primaryLoading={loading || deliveryCalculating}
        primaryLoadingLabel={deliveryCalculating ? uz.deliveryCalculating : uz.placingOrder}
      />
    </>
  );
}
