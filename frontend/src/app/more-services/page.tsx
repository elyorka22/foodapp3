'use client';

import Link from 'next/link';
import { ChevronLeft, Store } from 'lucide-react';
import { RestaurantListCard } from '@/components/restaurants/restaurant-list-card';
import { EmptyState } from '@/components/ui/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { Button } from '@/components/ui/button';
import { useUniqueShops } from '@/hooks/use-home-data';
import { uz } from '@/lib/uz';

function shopHref(shop: { id: string; slug: string; kind?: string }) {
  const slug = encodeURIComponent(shop.slug || shop.id);
  if (shop.kind === 'RESTAURANT') return `/restaurants/${slug}`;
  return `/shops/${slug}`;
}

export default function MoreServicesPage() {
  const shopsQuery = useUniqueShops();
  const shops = shopsQuery.data?.data ?? [];

  return (
    <main className="customer-page mx-auto min-h-screen max-w-lg bg-background pb-24">
      <header className="sticky top-0 z-30 bg-background/95 px-4 pb-2 pt-[calc(env(safe-area-inset-top,0px)+8px)] backdrop-blur-md">
        <div className="flex items-center gap-2">
          <Link
            href="/"
            className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full active:bg-zinc-100"
            aria-label={uz.back}
          >
            <ChevronLeft size={24} strokeWidth={2} />
          </Link>
          <h1 className="min-w-0 flex-1 truncate text-[20px] font-extrabold tracking-tight text-zinc-900">
            {uz.homeMoreServices}
          </h1>
        </div>
      </header>

      <section className="mt-4 space-y-3 px-4">
        {shopsQuery.isLoading &&
          [1, 2, 3].map((i) => (
            <div key={i} className="flex items-center gap-3">
              <Skeleton className="h-[95px] w-[150px] shrink-0 rounded-2xl shadow-none" />
              <div className="flex-1 space-y-2">
                <Skeleton className="h-4 w-40 shadow-none" />
                <Skeleton className="h-3 w-56 shadow-none" />
              </div>
            </div>
          ))}

        {shopsQuery.isError && (
          <EmptyState
            icon={Store}
            title={uz.restaurantsLoadError}
            description={
              shopsQuery.error instanceof Error ? shopsQuery.error.message : uz.checkConnection
            }
            action={
              <Button type="button" size="sm" onClick={() => shopsQuery.refetch()}>
                {uz.retry}
              </Button>
            }
          />
        )}

        {!shopsQuery.isLoading && !shopsQuery.isError && shops.length === 0 && (
          <EmptyState icon={Store} title={uz.uniqueShopsEmpty} />
        )}

        {!shopsQuery.isLoading &&
          !shopsQuery.isError &&
          shops.map((shop) => (
            <RestaurantListCard key={shop.id} restaurant={shop} href={shopHref(shop)} />
          ))}
      </section>
    </main>
  );
}
