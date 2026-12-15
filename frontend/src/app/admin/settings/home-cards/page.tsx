'use client';

import { useEffect, useState } from 'react';
import { toast } from 'sonner';
import { AdminPageGuard } from '@/components/admin/admin-page-guard';
import { EmptyState, LoadingState } from '@/components/admin/ui';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { useAdminSettings } from '@/hooks/use-admin-settings';
import { adminI18n as t } from '@/lib/admin-i18n';
import {
  DEFAULT_HOME_SERVICE_CARDS,
  mergeHomeServiceCard,
  resolveHomeServiceImageUrl,
  type HomeServiceCardKey,
  type HomeServiceCardLayout,
  type HomeServiceCards,
} from '@/lib/home-service-cards';
import { uploadImage } from '@/lib/upload';

const HOME_KEYS: HomeServiceCardKey[] = ['restaurants', 'flowers', 'moreTop', 'moreBottom'];
const MORE_KEYS: HomeServiceCardKey[] = ['products', 'cosmetics', 'pharmacy'];

const CARD_LABELS: Record<HomeServiceCardKey, string> = {
  restaurants: 'Restoranlar',
  flowers: 'Gullar',
  moreTop: 'Mahalliy xizmatlar · orqa',
  moreBottom: 'Mahalliy xizmatlar · old',
  products: 'Mahsulotlar',
  cosmetics: 'Kosmetika',
  pharmacy: 'Dorixona',
};

function cardsFromSettings(raw: Partial<HomeServiceCards> | undefined): HomeServiceCards {
  const keys = Object.keys(DEFAULT_HOME_SERVICE_CARDS) as HomeServiceCardKey[];
  const next = { ...DEFAULT_HOME_SERVICE_CARDS };
  for (const key of keys) {
    next[key] = mergeHomeServiceCard(key, raw?.[key]);
  }
  return next;
}

function PlacedImage({ layout }: { layout: HomeServiceCardLayout }) {
  const url = layout.imageUrl.trim();
  if (!url) return null;
  return (
    // eslint-disable-next-line @next/next/no-img-element -- admin preview of a positioned home image
    <img
      src={resolveHomeServiceImageUrl(url)}
      alt=""
      className="pointer-events-none absolute origin-center object-contain"
      style={{
        width: `${layout.widthPercent}%`,
        right: layout.right,
        bottom: layout.bottom,
        transform: layout.rotate !== 0 ? `rotate(${layout.rotate}deg)` : undefined,
      }}
    />
  );
}

function HomeCardsContent() {
  const { settings, save } = useAdminSettings();
  const [cards, setCards] = useState<HomeServiceCards | null>(null);
  const [selected, setSelected] = useState<HomeServiceCardKey>('restaurants');
  const [uploading, setUploading] = useState(false);

  useEffect(() => {
    if (!settings.data || cards) return;
    setCards(cardsFromSettings(settings.data.home_service_cards));
  }, [settings.data, cards]);

  if (settings.isLoading || !cards) return <LoadingState label={t.loading} />;
  if (settings.isError) {
    return (
      <EmptyState
        title={t.noData}
        description={settings.error instanceof Error ? settings.error.message : ''}
      />
    );
  }

  const layout = cards[selected];

  const update = (patch: Partial<HomeServiceCardLayout>) => {
    setCards({ ...cards, [selected]: { ...layout, ...patch } });
  };

  const onFile = async (file: File | undefined) => {
    if (!file) return;
    setUploading(true);
    try {
      const uploaded = await uploadImage(file);
      update({ imageUrl: uploaded.url });
    } catch (error) {
      toast.error(error instanceof Error ? error.message : t.homeCards.image);
    } finally {
      setUploading(false);
    }
  };

  const onSave = async () => {
    const keys = Object.keys(cards) as HomeServiceCardKey[];
    const body = { ...cards };
    for (const key of keys) {
      body[key] = mergeHomeServiceCard(key, cards[key]);
    }
    try {
      const saved = await save.mutateAsync({ home_service_cards: body });
      setCards(cardsFromSettings(saved.home_service_cards));
      toast.success(t.save);
    } catch (error) {
      toast.error(error instanceof Error ? error.message : t.noData);
    }
  };

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold">{t.homeCards.title}</h1>
          <p className="mt-1 max-w-2xl text-sm opacity-70">{t.homeCards.hint}</p>
        </div>
        <Button type="button" onClick={onSave} disabled={save.isPending || uploading}>
          {save.isPending ? t.loading : t.save}
        </Button>
      </div>

      <div className="rounded-xl border bg-white p-4 dark:border-white/10 dark:bg-zinc-900">
        <p className="text-sm font-semibold">{t.homeCards.preview}</p>
        <p className="mb-3 text-xs opacity-60">{t.homeCards.previewHint}</p>
        <div className="grid h-[228px] max-w-md grid-cols-[1.35fr_1fr] gap-2.5">
          <button
            type="button"
            onClick={() => setSelected('restaurants')}
            className="relative overflow-hidden rounded-[22px] bg-[#F5F5F7] text-left"
          >
            <PlacedImage layout={cards.restaurants} />
            <span className="relative z-10 block p-4 text-[20px] font-extrabold">Restoranlar</span>
          </button>
          <div className="grid grid-rows-2 gap-2.5">
            <button
              type="button"
              onClick={() => setSelected('flowers')}
              className="relative overflow-hidden rounded-[22px] bg-[#F5F5F7] text-left"
            >
              <PlacedImage layout={cards.flowers} />
              <span className="relative z-10 block p-3 text-[15px] font-extrabold">Gullar</span>
            </button>
            <button
              type="button"
              onClick={() => setSelected('moreTop')}
              className="relative overflow-hidden rounded-[22px] bg-[#F5F5F7] text-left"
            >
              <PlacedImage layout={cards.moreTop} />
              <span className="absolute inset-0">
                <PlacedImage layout={cards.moreBottom} />
              </span>
              <span className="relative z-10 block max-w-[70%] p-3 text-[15px] font-extrabold">
                Mahalliy xizmatlar
              </span>
            </button>
          </div>
        </div>
      </div>

      <div className="flex flex-wrap gap-2">
        {HOME_KEYS.map((key) => (
          <button
            key={key}
            type="button"
            onClick={() => setSelected(key)}
            className={`rounded-full px-3 py-1 text-sm font-semibold ${
              selected === key ? 'bg-zinc-900 text-white' : 'bg-zinc-100 text-zinc-800'
            }`}
          >
            {CARD_LABELS[key]}
          </button>
        ))}
      </div>

      <p className="text-sm font-semibold">{t.homeCards.morePage}</p>
      <div className="flex flex-wrap gap-2">
        {MORE_KEYS.map((key) => (
          <button
            key={key}
            type="button"
            onClick={() => setSelected(key)}
            className={`rounded-full px-3 py-1 text-sm font-semibold ${
              selected === key ? 'bg-zinc-900 text-white' : 'bg-zinc-100 text-zinc-800'
            }`}
          >
            {CARD_LABELS[key]}
          </button>
        ))}
      </div>

      <div className="grid gap-3 rounded-xl border bg-white p-4 sm:grid-cols-2 dark:border-white/10 dark:bg-zinc-900">
        <div className="sm:col-span-2">
          <label className="mb-1 block text-xs text-zinc-500">{t.homeCards.image}</label>
          <Input value={layout.imageUrl} onChange={(event) => update({ imageUrl: event.target.value })} />
          <input
            className="mt-2 block text-sm"
            type="file"
            accept="image/*"
            disabled={uploading}
            onChange={(event) => onFile(event.target.files?.[0])}
          />
        </div>
        <NumberField
          label={t.homeCards.width}
          value={layout.widthPercent}
          onChange={(widthPercent) => update({ widthPercent })}
        />
        <NumberField label={t.homeCards.right} value={layout.right} onChange={(right) => update({ right })} />
        <NumberField
          label={t.homeCards.bottom}
          value={layout.bottom}
          onChange={(bottom) => update({ bottom })}
        />
        <NumberField
          label={t.homeCards.rotate}
          value={layout.rotate}
          onChange={(rotate) => update({ rotate })}
        />
      </div>
    </div>
  );
}

function NumberField({
  label,
  value,
  onChange,
}: {
  label: string;
  value: number;
  onChange: (value: number) => void;
}) {
  const [text, setText] = useState(String(value));

  useEffect(() => {
    setText(String(value));
  }, [value]);

  return (
    <div>
      <label className="mb-1 block text-xs text-zinc-500">{label}</label>
      <Input
        type="text"
        inputMode="decimal"
        value={text}
        onChange={(event) => {
          const raw = event.target.value.replace(',', '.');
          setText(raw);
          const next = Number(raw);
          if (raw !== '' && raw !== '-' && Number.isFinite(next)) onChange(next);
        }}
      />
    </div>
  );
}

export default function AdminHomeCardsPage() {
  return (
    <AdminPageGuard permission="settings">
      <HomeCardsContent />
    </AdminPageGuard>
  );
}
