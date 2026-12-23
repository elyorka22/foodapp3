'use client';

import { useEffect } from 'react';
import { useParams, useRouter } from 'next/navigation';
import { MerchantCategoriesPage } from '@/components/admin/merchant-categories-page';
import { useAdminBusinessTypes } from '@/hooks/use-admin-business-types';

export default function StoreTypeCategoriesPage() {
  const { slug } = useParams<{ slug: string }>();
  const router = useRouter();
  const types = useAdminBusinessTypes();
  const type = (types.list.data ?? []).find((t) => t.slug === slug);
  const name = type?.name ?? slug;
  const localShop = slug.toLowerCase() === 'local';

  useEffect(() => {
    if (!localShop) return;
    router.replace(`/admin/stores/type/${encodeURIComponent(slug)}`);
  }, [localShop, router, slug]);

  if (localShop) return null;

  return (
    <MerchantCategoriesPage
      title={`${name} — mahsulot kategoriyalari`}
      vertical="store"
      listHref={`/admin/stores/type/${encodeURIComponent(slug)}`}
      typeSlug={slug}
    />
  );
}
