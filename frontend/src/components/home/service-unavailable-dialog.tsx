'use client';

import Link from 'next/link';
import { ChevronLeft, MapPinOff } from 'lucide-react';
import { uz } from '@/lib/uz';

type Props = {
  open: boolean;
  onClose: () => void;
  serviceName?: string;
};

export function ServiceUnavailableDialog({ open, onClose, serviceName }: Props) {
  if (!open) return null;
  const title = serviceName?.trim() || uz.serviceUnavailableTitle;
  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 px-7"
      onClick={onClose}
    >
      <div
        className="w-full max-w-sm rounded-[28px] bg-white px-6 pb-5 pt-7 text-center shadow-[0_24px_60px_rgba(0,0,0,0.18)]"
        onClick={(event) => event.stopPropagation()}
        role="dialog"
        aria-modal="true"
        aria-labelledby="service-closed-title"
      >
        <div className="mx-auto flex h-16 w-16 items-center justify-center rounded-full bg-[#F5F5F7]">
          <MapPinOff size={28} strokeWidth={2} className="text-zinc-900" aria-hidden />
        </div>
        <h2
          id="service-closed-title"
          className="mt-[18px] text-[20px] font-extrabold leading-tight text-zinc-900"
        >
          {title}
        </h2>
        <p className="mt-2 text-[15px] font-medium leading-snug text-zinc-500">
          {uz.serviceUnavailableInCity}
        </p>
        <button
          type="button"
          onClick={onClose}
          className="mt-[22px] h-[52px] w-full rounded-2xl bg-zinc-900 text-[16px] font-bold text-white active:bg-zinc-800"
        >
          {uz.serviceUnavailableOk}
        </button>
      </div>
    </div>
  );
}

/** Full page shown when a service is switched off in the selected city. */
export function ServiceClosedPage() {
  return (
    <main className="customer-page mx-auto flex min-h-screen max-w-lg flex-col bg-background px-4 pb-24">
      <header className="sticky top-0 z-30 -mx-4 bg-background/95 px-4 pb-3 pt-[calc(env(safe-area-inset-top,0px)+8px)]">
        <Link
          href="/"
          className="flex h-10 w-10 items-center justify-center rounded-full active:bg-zinc-100"
          aria-label={uz.back}
        >
          <ChevronLeft size={24} strokeWidth={2} />
        </Link>
      </header>
      <div className="flex flex-1 flex-col items-center justify-center px-6 pb-16 text-center">
        <div className="flex h-16 w-16 items-center justify-center rounded-full bg-white">
          <MapPinOff size={28} strokeWidth={2} className="text-zinc-900" aria-hidden />
        </div>
        <h1 className="mt-[18px] text-[20px] font-extrabold leading-tight text-zinc-900">
          {uz.serviceUnavailableTitle}
        </h1>
        <p className="mt-2 text-[15px] font-medium leading-snug text-zinc-500">
          {uz.serviceUnavailableInCity}
        </p>
      </div>
    </main>
  );
}
