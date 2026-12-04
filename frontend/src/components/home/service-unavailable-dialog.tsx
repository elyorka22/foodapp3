'use client';

import Link from 'next/link';
import { ChevronLeft } from 'lucide-react';
import { uz } from '@/lib/uz';

type Props = {
  open: boolean;
  onClose: () => void;
};

export function ServiceUnavailableDialog({ open, onClose }: Props) {
  if (!open) return null;
  return (
    <div
      className="fixed inset-0 z-50 flex items-end justify-center bg-black/40 p-4 sm:items-center"
      onClick={onClose}
    >
      <div
        className="w-full max-w-sm rounded-3xl bg-white p-5"
        onClick={(event) => event.stopPropagation()}
        role="dialog"
      >
        <p className="text-[16px] font-bold leading-snug text-zinc-900">
          {uz.serviceUnavailableInCity}
        </p>
        <button
          type="button"
          onClick={onClose}
          className="mt-4 h-11 w-full rounded-full bg-zinc-900 text-[15px] font-bold text-white"
        >
          OK
        </button>
      </div>
    </div>
  );
}

/** Full page shown when a service is switched off in the selected city. */
export function ServiceClosedPage() {
  return (
    <main className="customer-page mx-auto min-h-screen max-w-lg bg-background px-4 pb-24">
      <header className="sticky top-0 z-30 -mx-4 bg-background/95 px-4 pb-3 pt-[calc(env(safe-area-inset-top,0px)+8px)]">
        <Link
          href="/"
          className="flex h-10 w-10 items-center justify-center rounded-full active:bg-zinc-100"
          aria-label={uz.back}
        >
          <ChevronLeft size={24} strokeWidth={2} />
        </Link>
      </header>
      <p className="mt-6 text-[16px] font-bold leading-snug text-zinc-900">
        {uz.serviceUnavailableInCity}
      </p>
    </main>
  );
}
