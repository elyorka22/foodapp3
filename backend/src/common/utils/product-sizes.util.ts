import { Prisma } from '@prisma/client';

export type ProductSizeJson = {
  id: string;
  label: string;
  price: number;
  comparePrice: number | null;
  detail: string | null;
  sortOrder: number;
};

export function mapProductSizes(
  sizes:
    | Array<{
        id: string;
        label: string;
        price: Prisma.Decimal | number;
        comparePrice?: Prisma.Decimal | number | null;
        detail?: string | null;
        sortOrder?: number;
      }>
    | null
    | undefined,
): ProductSizeJson[] {
  if (!sizes) return [];
  return sizes.map((size) => ({
    id: size.id,
    label: size.label,
      price: Number(size.price),
      comparePrice: size.comparePrice != null ? Number(size.comparePrice) : null,
      detail: size.detail ?? null,
    sortOrder: size.sortOrder ?? 0,
  }));
}
