import { BadRequestException } from '@nestjs/common';
import { ProductSaleUnit } from '@prisma/client';

export const PRODUCT_SALE_GRAMS = [100, 200, 300, 500];

export function resolveSalePack(
  saleUnit: ProductSaleUnit | string | undefined,
  saleGrams: number | null | undefined,
): { saleUnit: ProductSaleUnit; saleGrams: number | null } {
  const unit = (saleUnit ?? 'dona') as ProductSaleUnit;
  if (unit === 'gr') {
    if (saleGrams == null || !PRODUCT_SALE_GRAMS.includes(saleGrams)) {
      throw new BadRequestException('Choose 100, 200, 300, or 500 grams');
    }
    return { saleUnit: unit, saleGrams };
  }
  return { saleUnit: unit, saleGrams: null };
}
