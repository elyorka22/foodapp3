import { redirect } from 'next/navigation';
import { StoreTypeDirectory } from '@/components/stores/store-type-directory';

type Props = {
  params: Promise<{ type: string }>;
};

/**
 * Type directory: vertical list of shops (e.g. /stores/flowers).
 * Individual shop menu (categories) stays at /shops/[slug].
 * Legacy category-grid hub kept in store-type-hub.tsx for reuse as shop interior.
 */
export default async function StoreTypePage({ params }: Props) {
  const raw = (await params).type;
  const segment = decodeURIComponent(raw ?? '').trim().toLowerCase();
  const type = segment;

  if (!type) redirect('/stores');

  return <StoreTypeDirectory type={type} />;
}
