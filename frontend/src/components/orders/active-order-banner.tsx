'use client';

import Link from 'next/link';
import { useActiveOrder } from '@/hooks/use-active-order';
import { formatSum } from '@/lib/format-sum';
import { uz } from '@/lib/uz';

function statusText(status: string | undefined, loading: boolean): string {
  if (!status) return loading ? uz.loading : uz.orderTracking;
  return uz.orderStatus[status] ?? status;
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
      {order.items && order.items.length > 0 ? (
        <ul className="mt-2.5 space-y-1">
          {order.items.map((item, index) => (
            <li
              key={`${item.name}-${index}`}
              className="flex items-start justify-between gap-2 text-[13px] text-zinc-800"
            >
              <span className="min-w-0">{item.name}</span>
              <span className="shrink-0 font-bold">× {item.quantity}</span>
            </li>
          ))}
        </ul>
      ) : null}
      <p className="mt-1.5 text-[15px] font-bold text-zinc-900">{formatSum(order.total)}</p>
    </Link>
  );
}
