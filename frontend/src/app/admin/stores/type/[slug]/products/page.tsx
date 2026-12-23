'use client';

import { useEffect } from 'react';
import { useParams, useRouter } from 'next/navigation';
import { AdminProductsPage } from '@/components/admin/admin-products-page';
import { SharedCatalogProductsPage } from '@/components/admin/shared-catalog-products-page';
import { useAdminBusinessTypes } from '@/hooks/use-admin-business-types';

export default function StoreTypeProductsPage() {
  const { slug } = useParams<{ slug: string }>();
  const router = useRouter();
  const types = useAdminBusinessTypes();
  const type = (types.list.data ?? []).find((t) => t.slug === slug);
  const title = `${type?.name ?? slug} — mahsulotlar`;
  const localShop = slug.toLowerCase() === 'local';

  useEffect(() => {
    if (!localShop) return;
    router.replace(`/admin/stores/type/${encodeURIComponent(slug)}`);
  }, [localShop, router, slug]);

  if (localShop) return null;

  if (type?.menuMode === 'SHARED_CATALOG') {
    return <SharedCatalogProductsPage typeSlug={slug} pageTitle={title} />;
  }

  return (
    <AdminProductsPage
      vertical="store"
      typeSlug={slug}
      pageTitle={title}
    />
  );
}
