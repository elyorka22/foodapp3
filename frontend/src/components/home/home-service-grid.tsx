'use client';

import { useState } from 'react';
import Link from 'next/link';
import { ArrowRight, Flower2, UtensilsCrossed } from 'lucide-react';
import { clsx } from 'clsx';
import { uz } from '@/lib/uz';
import type { LucideIcon } from 'lucide-react';
import { usePublicSettings } from '@/hooks/use-public-settings';
import { useBusinessTypes } from '@/hooks/use-business-types';
import type { BusinessType } from '@/lib/api/business';
import {
  mergeHomeServiceCard,
  resolveHomeServiceImageUrl,
  type HomeServiceCardLayout,
} from '@/lib/home-service-cards';
import {
  homeHrefForType,
  isRestaurantHomeType,
  layoutForBusinessType,
} from '@/lib/home-service-type';
import { isServiceClosed, useCityServices } from '@/hooks/use-city-services';
import { ServiceUnavailableDialog } from '@/components/home/service-unavailable-dialog';
import { Skeleton } from '@/components/ui/skeleton';

const FLOWER_SLUGS = ['flowers', 'flower'];
const GIFT_SLUGS = ['gift', 'gifts', 'present', 'presents'];

export function findHomeType(
  types: BusinessType[],
  slugs: string[],
): BusinessType | null {
  return (
    types.find((type) => slugs.includes((type.slug ?? '').toLowerCase())) ?? null
  );
}

export function homeFlowerType(types: BusinessType[]): BusinessType | null {
  return findHomeType(types, FLOWER_SLUGS);
}

export function homeGiftType(types: BusinessType[]): BusinessType | null {
  return findHomeType(types, GIFT_SLUGS);
}

type LaunchTile = {
  key: string;
  name: string;
  slug: string;
  href: string;
  eta: string;
  icon: LucideIcon;
  wide?: boolean;
  badge?: string | null;
  layout: HomeServiceCardLayout | null;
};

function ServiceTile({ tile }: { tile: LaunchTile }) {
  const Icon = tile.icon;
  const [imageFailed, setImageFailed] = useState(false);
  const [blockedOpen, setBlockedOpen] = useState(false);
  const servicesQuery = useCityServices();
  const closed = isServiceClosed(servicesQuery.data, tile.slug);
  const layout = tile.layout;
  const showImage = Boolean(layout?.imageUrl) && !imageFailed;

  return (
    <>
      <Link
        href={tile.href}
        onClick={(event) => {
          if (!closed) return;
          event.preventDefault();
          setBlockedOpen(true);
        }}
        className="relative block h-full overflow-hidden rounded-[22px] bg-background transition active:scale-[0.98]"
      >
        <div
          className="pointer-events-none absolute inset-0 overflow-hidden rounded-[22px]"
          aria-hidden
        >
          {showImage && layout ? (
            // eslint-disable-next-line @next/next/no-img-element -- remote or static asset with absolute positioning
            <img
              src={resolveHomeServiceImageUrl(layout.imageUrl)}
              alt=""
              loading="eager"
              decoding="async"
              className="absolute object-contain origin-center"
              style={{
                width: `${layout.widthPercent}%`,
                right: layout.right,
                bottom: layout.bottom,
                transform:
                  layout.rotate !== 0 ? `rotate(${layout.rotate}deg)` : undefined,
              }}
              onError={() => setImageFailed(true)}
            />
          ) : (
            <div
              className={clsx(
                'absolute bottom-2 right-2 flex items-center justify-center rounded-full bg-gradient-to-br from-[#E4E4E7] to-[#F4F4F5]',
                tile.wide ? 'h-[84px] w-[84px]' : 'h-[56px] w-[56px]',
              )}
            >
              <Icon
                size={tile.wide ? 36 : 26}
                strokeWidth={1.6}
                className="text-zinc-800"
              />
            </div>
          )}
        </div>

        <div className={clsx('relative z-10 flex h-full flex-col', tile.wide ? 'p-4' : 'p-3')}>
          <div className="min-w-0 max-w-[70%]">
            <p
              className={clsx(
                'font-extrabold leading-tight text-zinc-900',
                tile.wide ? 'text-[20px]' : 'text-[13px] sm:text-[15px]',
              )}
            >
              {tile.name}
            </p>
            <p
              className={clsx(
                'mt-0.5 font-medium text-zinc-400',
                tile.wide ? 'text-[13px]' : 'text-[11px] sm:text-[12px]',
              )}
            >
              {tile.eta}
            </p>
          </div>

          {tile.badge ? (
            <span className="mt-auto inline-flex w-fit rounded-full bg-zinc-900 px-2.5 py-1 text-[11px] font-bold text-white">
              {tile.badge}
            </span>
          ) : (
            <span className="mt-auto" />
          )}
        </div>
      </Link>
      <ServiceUnavailableDialog
        open={blockedOpen}
        serviceName={tile.name}
        onClose={() => setBlockedOpen(false)}
      />
    </>
  );
}

function tileFromType(
  type: BusinessType | null,
  fallback: Omit<LaunchTile, 'layout' | 'name' | 'slug' | 'href' | 'eta'> & {
    name: string;
    slug: string;
    href: string;
    eta: string;
  },
  cards: Parameters<typeof layoutForBusinessType>[1],
): LaunchTile {
  const name = type?.name?.trim() || fallback.name;
  const slug = type?.slug?.trim() || fallback.slug;
  const href = type ? homeHrefForType(type) : fallback.href;
  const described = type?.description?.trim();
  const eta = fallback.wide
    ? described || `${uz.homeServiceFoodFrom} · ${fallback.eta}`
    : described || fallback.eta;

  return {
    ...fallback,
    name,
    slug,
    href,
    eta,
    badge:
      fallback.wide && (type == null || isRestaurantHomeType(type))
        ? uz.homeServiceDeliveryBadge
        : null,
    layout: type ? layoutForBusinessType(type, cards) : null,
  };
}

function MoreFanImage({
  layout,
  layer,
}: {
  layout: HomeServiceCardLayout;
  layer: number;
}) {
  const [failed, setFailed] = useState(false);
  const url = layout.imageUrl.trim();
  if (!url || failed) return null;
  return (
    // eslint-disable-next-line @next/next/no-img-element -- positioned home-service asset
    <img
      src={resolveHomeServiceImageUrl(url)}
      alt=""
      className="pointer-events-none absolute object-contain origin-center"
      style={{
        zIndex: layer,
        width: `${layout.widthPercent}%`,
        right: layout.right,
        bottom: layout.bottom,
        transform: layout.rotate !== 0 ? `rotate(${layout.rotate}deg)` : undefined,
      }}
      onError={() => setFailed(true)}
    />
  );
}

function MoreServicesCard({
  top,
  bottom,
}: {
  top: HomeServiceCardLayout;
  bottom: HomeServiceCardLayout;
}) {
  return (
    <Link
      href="/categories"
      className="relative flex h-full flex-col overflow-hidden rounded-[22px] bg-background p-3 transition active:scale-[0.98]"
    >
      <div className="pointer-events-none absolute inset-0" aria-hidden>
        <MoreFanImage layout={top} layer={1} />
        <MoreFanImage layout={bottom} layer={2} />
      </div>
      <p className="relative z-10 max-w-[62%] text-[13px] font-extrabold leading-tight text-zinc-900 sm:text-[15px]">
        {uz.homeMoreServices}
      </p>
      <span className="relative z-10 mt-auto flex h-8 w-8 items-center justify-center rounded-full bg-white text-zinc-800">
        <ArrowRight size={16} strokeWidth={2.25} />
      </span>
    </Link>
  );
}

export function HomeServiceGrid() {
  const settingsQuery = usePublicSettings();
  const { data: settings } = settingsQuery;
  const { data: types = [], isLoading } = useBusinessTypes();
  const cards = settings?.home_service_cards;
  const settingsReady = settingsQuery.isSuccess || settingsQuery.isError;

  if ((isLoading && types.length === 0) || !settingsReady) {
    return (
      <section className="grid h-[228px] grid-cols-2 gap-2.5" aria-label={uz.categories}>
        <Skeleton className="h-full rounded-[22px] shadow-none" />
        <div className="grid h-full grid-rows-2 gap-2.5">
          <Skeleton className="rounded-[22px] shadow-none" />
          <Skeleton className="rounded-[22px] shadow-none" />
        </div>
      </section>
    );
  }

  const restaurant =
    types.find((type) => isRestaurantHomeType(type)) ?? null;
  const flowers = homeFlowerType(types);

  const foodTile = tileFromType(
    restaurant,
    {
      key: 'food',
      name: uz.homeServiceRestaurants,
      slug: 'restaurant',
      href: '/restaurants',
      eta: uz.homeServiceRestaurantsEta,
      icon: UtensilsCrossed,
      wide: true,
    },
    cards,
  );
  const flowerTile = tileFromType(
    flowers,
    {
      key: 'flowers',
      name: uz.homeServiceFlowers,
      slug: 'flowers',
      href: '/stores/flowers',
      eta: uz.homeServiceFlowersEta,
      icon: Flower2,
    },
    cards,
  );

  return (
    <section className="grid h-[228px] grid-cols-2 gap-2.5" aria-label={uz.categories}>
      <ServiceTile tile={foodTile} />
      <div className="grid h-full grid-rows-2 gap-2.5">
        <ServiceTile tile={flowerTile} />
        <MoreServicesCard
          top={mergeHomeServiceCard('moreTop', cards?.moreTop)}
          bottom={mergeHomeServiceCard('moreBottom', cards?.moreBottom)}
        />
      </div>
    </section>
  );
}
