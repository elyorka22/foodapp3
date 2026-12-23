'use client';

import { useEffect } from 'react';
import { useParams, useRouter } from 'next/navigation';
import { AdminBannersPage } from '@/components/admin/admin-banners-page';
import { useAdminBusinessTypes } from '@/hooks/use-admin-business-types';

export default function StoreTypeBannersPage() {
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
    <AdminBannersPage
      title={`${name} — bannerlar`}
      vertical="store"
      typeSlug={slug}
    />
  );
}
