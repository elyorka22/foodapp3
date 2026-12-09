'use client';

import Link from 'next/link';
import { ChevronRight } from 'lucide-react';
import { useActiveOrder } from '@/hooks/use-active-order';
import { formatSum } from '@/lib/format-sum';
import { uz } from '@/lib/uz';

function statusText(status: string | undefined, loading: boolean): string {
  if (!status) return loading ? uz.loading : uz.orderTracking;
  return uz.orderStatus[status] ?? status;
}

export function ActiveOrderBanner() {
  const { order, isLoading, isActive } = useActiveOrder();

  if (!isActive) return null;

  return (
    <div className="sticky top-0 z-30 bg-[#F5F5F7]/95 px-4 pb-2 pt-[max(8px,env(safe-area-inset-top))] backdrop-blur-sm">
    <Link
      href="/cart"
      className="flex items-center gap-3 rounded-2xl border border-zinc-200 bg-white px-3.5 py-2.5 shadow-[0_4px_16px_rgba(15,23,42,0.05)] active:scale-[0.99]"
    >
      <span className="min-w-0 flex-1">
        <span className="block text-[12px] font-semibold text-zinc-500">{uz.orderTracking}</span>
        <span className="mt-0.5 block truncate text-[16px] font-bold text-zinc-900">
          {statusText(order?.status, isLoading)}
        </span>
      </span>
      <ChevronRight size={20} className="shrink-0 text-zinc-400" aria-hidden />
    </Link>
    </div>
  );
}

export function ActiveOrderDetails() {
  const { token, order, orderNumber, isActive } = useActiveOrder();
  if (!isActive || !order) return null;

  const restaurantName = order.restaurant?.name ?? order.business?.name;

  return (
    <Link
      href={token ? `/track/${token}` : '/cart'}
      className="block rounded-2xl border border-zinc-200 bg-white p-3.5 shadow-[0_4px_16px_rgba(15,23,42,0.05)]"
    >
      <p className="text-[12px] font-semibold text-zinc-500">{uz.orderTracking}</p>
      <p className="mt-1 text-[16px] font-bold text-zinc-900">
        {statusText(order.status, false)}
      </p>
      {orderNumber ? (
        <p className="mt-2 text-[13px] text-zinc-600">{uz.orderNumber(orderNumber)}</p>
      ) : null}
      {restaurantName ? (
        <p className="mt-0.5 truncate text-[13px] text-zinc-600">{restaurantName}</p>
      ) : null}
      <p className="mt-1.5 text-[15px] font-bold text-zinc-900">{formatSum(order.total)}</p>
    </Link>
  );
}
