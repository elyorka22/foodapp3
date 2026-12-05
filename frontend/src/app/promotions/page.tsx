'use client';

import { usePublicSettings } from '@/hooks/use-public-settings';
import { uz } from '@/lib/uz';

export default function PromotionsPage() {
  const { data } = usePublicSettings();
  const offers = data?.offers;
  const lines: string[] = [];
  if (offers?.free_delivery_from) {
    lines.push(`${offers.free_delivery_from} so‘mdan yetkazish bepul`);
  }
  if (offers?.first_order) {
    const value =
      offers.first_order.type === 'FIXED'
        ? `${offers.first_order.value} so‘m`
        : `${offers.first_order.value}%`;
    lines.push(`Birinchi buyurtmaga ${value} chegirma`);
  }
  if (offers?.happy_hour) {
    lines.push(
      `${offers.happy_hour.start}–${offers.happy_hour.end} oralig‘ida ${offers.happy_hour.percent}% chegirma`,
    );
  }

  return (
    <main className="mx-auto min-h-screen max-w-lg bg-background px-4 pb-8 pt-[calc(env(safe-area-inset-top,0px)+12px)]">
      <h1 className="mb-4 text-xl font-bold text-foreground">{uz.promotionsTitle}</h1>
      {lines.length === 0 ? (
        <p className="text-[15px] leading-6 text-zinc-500">{uz.promotionsEmptyHint}</p>
      ) : (
        <ul className="space-y-3">
          {lines.map((line) => (
            <li
              key={line}
              className="rounded-2xl bg-white px-4 py-4 text-[15px] font-semibold text-zinc-900"
            >
              {line}
            </li>
          ))}
        </ul>
      )}
      <p className="mt-4 text-[13px] leading-5 text-zinc-500">
        Promo kodni buyurtma berishda kiritish mumkin. Kod va avtomatik chegirma birga qo‘shilmaydi.
      </p>
    </main>
  );
}
