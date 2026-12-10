import type { ReactNode } from 'react';
import Link from 'next/link';
import { uz } from '@/lib/uz';

const ORANGE = '#FF6A00';
const TRACK = '#E4E4E7';

function progressFill(status: string): number {
  switch (status) {
    case 'PENDING':
      return 0.45;
    case 'ACCEPTED':
      return 1;
    case 'PREPARING':
      return 1.55;
    case 'COURIER_ASSIGNED':
      return 2.2;
    case 'ARRIVED_AT_RESTAURANT':
      return 2.6;
    case 'PICKED_UP':
      return 3;
    case 'DELIVERING':
      return 3.45;
    case 'DELIVERED':
      return 4;
    default:
      return 0;
  }
}

function Segment({ amount }: { amount: number }) {
  const width = Math.max(0, Math.min(1, amount)) * 100;
  return (
    <span className="relative h-1.5 flex-1 overflow-hidden rounded-full" style={{ background: TRACK }}>
      <span className="absolute inset-y-0 left-0" style={{ width: `${width}%`, background: ORANGE }} />
    </span>
  );
}

export function OrderStatusWindow({
  orderNumber,
  status,
  estimatedMinutes,
  href,
  footer,
}: {
  orderNumber: string;
  status: string;
  estimatedMinutes?: number | null;
  href?: string;
  footer?: ReactNode;
}) {
  const cancelled = status === 'CANCELLED';
  const headline = cancelled
    ? uz.orderCancelled
    : uz.orderHeadline[status] ?? uz.orderStatus[status] ?? status;
  const minutes = estimatedMinutes ?? 0;
  const showMinutes = !cancelled && minutes > 0;

  const card = (
    <div className="rounded-[20px] bg-white px-4 pb-3.5 pt-4 shadow-[0_4px_18px_rgba(15,23,42,0.08)]">
      {orderNumber ? (
        <p className="text-[13px] font-semibold text-zinc-500">{uz.orderNumberMark(orderNumber)}</p>
      ) : null}
      <div className="mt-1.5 flex items-start justify-between gap-3">
        <p
          className={`text-[20px] font-extrabold leading-tight ${
            cancelled ? 'text-red-600' : 'text-zinc-900'
          }`}
        >
          {headline}
        </p>
        {showMinutes ? (
          <p className="shrink-0 text-[20px] font-extrabold leading-tight text-zinc-900">
            {uz.minutesShort(minutes)}
          </p>
        ) : null}
      </div>
      {!cancelled ? (
        <div className="mt-3.5 flex gap-1.5">
          {[0, 1, 2, 3].map((index) => (
            <Segment key={index} amount={progressFill(status) - index} />
          ))}
        </div>
      ) : null}
      {footer ? <div className="mt-3 border-t border-zinc-200 pt-2.5">{footer}</div> : null}
    </div>
  );

  if (!href) return card;
  return (
    <Link href={href} className="block">
      {card}
    </Link>
  );
}
