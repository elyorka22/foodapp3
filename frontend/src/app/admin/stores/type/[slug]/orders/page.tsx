'use client';

import { useEffect } from 'react';
import { useParams, useRouter } from 'next/navigation';
import { AdminOrdersView } from '@/components/admin/admin-orders-view';
import { useAdminBusinessTypes } from '@/hooks/use-admin-business-types';
import { adminI18n } from '@/lib/admin-i18n';

export default function StoreTypeOrdersPage() {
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
    <AdminOrdersView
      title={`${name} — buyurtmalar`}
      vertical="store"
      businessType={slug}
      merchantColumnLabel={adminI18n.orders.store}
    />
  );
}
