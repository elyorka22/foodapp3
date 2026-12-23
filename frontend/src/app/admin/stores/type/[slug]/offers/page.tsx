'use client';

import { Suspense, useEffect } from 'react';
import { useParams, useRouter, useSearchParams } from 'next/navigation';
import { StoreCatalogOffersPage } from '@/components/admin/store-catalog-offers-page';
import { useAdminBusinessTypes } from '@/hooks/use-admin-business-types';
import { LoadingState } from '@/components/admin/ui';

function StoreTypeOffersInner() {
  const { slug } = useParams<{ slug: string }>();
  const router = useRouter();
  const search = useSearchParams();
  const types = useAdminBusinessTypes();
  const type = (types.list.data ?? []).find((t) => t.slug === slug);
  const localShop = slug.toLowerCase() === 'local';

  useEffect(() => {
    if (!localShop) return;
    router.replace(`/admin/stores/type/${encodeURIComponent(slug)}`);
  }, [localShop, router, slug]);

  if (localShop) return null;

  return (
    <StoreCatalogOffersPage
      typeSlug={slug}
      typeName={type?.name}
      initialBusinessId={search.get('businessId') ?? undefined}
    />
  );
}

export default function StoreTypeOffersPage() {
  return (
    <Suspense fallback={<LoadingState label="Yuklanmoqda..." />}>
      <StoreTypeOffersInner />
    </Suspense>
  );
}
