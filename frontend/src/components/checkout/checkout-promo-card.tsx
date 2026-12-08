'use client';

import { useState } from 'react';
import { ChevronDown } from 'lucide-react';
import { clsx } from 'clsx';
import { uz } from '@/lib/uz';
import { Button } from '@/components/ui/button';

type Props = {
  promoCode: string;
  onPromoCodeChange: (value: string) => void;
  onApply: () => void;
  validating: boolean;
  message: string;
  defaultOpen?: boolean;
};

export function CheckoutPromoCard({
  promoCode,
  onPromoCodeChange,
  onApply,
  validating,
  message,
  defaultOpen = false,
}: Props) {
  const [open, setOpen] = useState(defaultOpen);

  return (
    <div className="overflow-hidden rounded-2xl bg-white shadow-[0_4px_16px_rgba(15,23,42,0.05)]">
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        className="flex w-full items-center justify-between px-3.5 py-2.5 text-left"
      >
        <span className="text-[14px] font-semibold text-zinc-900">{uz.checkoutPromoLabel}</span>
        <ChevronDown
          size={18}
          className={clsx('text-zinc-400 transition-transform', open && 'rotate-180')}
        />
      </button>
      {open ? (
        <div className="border-t border-zinc-100 px-3.5 pb-3 pt-2">
          <div className="flex gap-2">
            <input
              type="text"
              value={promoCode}
              onChange={(e) => onPromoCodeChange(e.target.value.toUpperCase())}
              placeholder={uz.promoCode}
              className="h-10 min-w-0 flex-1 rounded-xl border-0 bg-[#FAFAFA] px-3 text-[14px] outline-none ring-1 ring-zinc-100 focus:ring-2 focus:ring-[#18181B]/30"
            />
            <Button
              type="button"
              variant="secondary"
              onClick={onApply}
              disabled={validating}
              className="h-10 shrink-0 rounded-xl px-3.5 text-[14px]"
            >
              {validating ? '...' : uz.apply}
            </Button>
          </div>
          {message ? (
            <p className="mt-2 text-[13px] font-medium text-[#18181B]">{message}</p>
          ) : null}
        </div>
      ) : null}
    </div>
  );
}
