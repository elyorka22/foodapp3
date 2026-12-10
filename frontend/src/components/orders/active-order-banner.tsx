'use client';

import { useActiveOrder } from '@/hooks/use-active-order';
import { formatSum } from '@/lib/format-sum';
import { OrderStatusWindow } from '@/components/orders/order-status-card';

export function ActiveOrderDetails({ showItems = true }: { showItems?: boolean }) {
  const { token, order, orderNumber, isActive } = useActiveOrder();
  if (!isActive || !order) return null;

  const restaurantName = order.restaurant?.name ?? order.business?.name;
  const number = order.orderNumber || orderNumber || '';

  const footer = showItems ? (
    <div>
      {restaurantName ? <p className="truncate text-[13px] text-zinc-600">{restaurantName}</p> : null}
      {order.items && order.items.length > 0 ? (
        <ul className="mt-2 space-y-1">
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
    </div>
  ) : null;

  return (
    <OrderStatusWindow
      orderNumber={number}
      status={order.status}
      estimatedMinutes={order.estimatedMinutes}
      href={token ? `/track/${token}` : '/cart'}
      footer={footer}
    />
  );
}
