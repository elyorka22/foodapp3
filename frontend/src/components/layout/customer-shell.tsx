'use client';

import { useEffect } from 'react';
import { usePathname } from 'next/navigation';
import { FavoritesProvider } from '@/components/favorites/favorites-provider';
import { ActiveOrderBanner } from '@/components/orders/active-order-banner';
import { BottomNav } from './bottom-nav';

const STAFF_PREFIXES = ['/login', '/staff', '/admin', '/manager', '/business', '/restaurant', '/courier'];

/** Minimal pages embedded in the mobile app WebView — no web bottom nav. */
const EMBED_PATHS: string[] = [];

/** Legal pages render without global footer/nav clutter. */
const LEGAL_PATHS = ['/privacy', '/terms', '/delete-account'];

/** Global SiteHeader removed — only the home page shows HomeTopBar inside its own layout. */
export function CustomerShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const isStaff = STAFF_PREFIXES.some((p) => pathname === p || pathname.startsWith(`${p}/`));
  const isEmbed = EMBED_PATHS.some((p) => pathname === p || pathname.startsWith(`${p}/`));
  const isLegal = LEGAL_PATHS.some((p) => pathname === p || pathname.startsWith(`${p}/`));
  const isHome = pathname === '/';

  useEffect(() => {
    if (isStaff) return;
    document.documentElement.classList.remove('dark');
    document.documentElement.style.colorScheme = 'light';
  }, [isStaff, pathname]);

  if (isStaff || isEmbed || isLegal) {
    return <>{children}</>;
  }

  return (
    <FavoritesProvider>
    <div className="min-h-screen bg-transparent">
      <ActiveOrderBanner />
      <div className={isHome ? undefined : 'pb-[calc(5.75rem+env(safe-area-inset-bottom,0px))]'}>
        {children}
      </div>
      <BottomNav />
    </div>
    </FavoritesProvider>
  );
}
