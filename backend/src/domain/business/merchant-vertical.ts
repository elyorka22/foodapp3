import { BusinessMenuMode, Prisma } from '@prisma/client';

/** Restaurant = food delivery. Store = flowers and local shops. */
export type MerchantVertical = 'restaurant' | 'store';

/**
 * Vertical filter based on BusinessType.menuMode (with legacy kind/slug fallback).
 */
export function businessWhereForVertical(
  vertical?: MerchantVertical,
): Prisma.BusinessWhereInput | undefined {
  if (!vertical) return undefined;

  if (vertical === 'restaurant') {
    return {
      OR: [
        {
          businessType: {
            menuMode: BusinessMenuMode.GLOBAL_DISH,
            isActive: true,
            deletedAt: null,
          },
        },
        // Legacy rows without a type
        { businessTypeId: null },
      ],
    };
  }

  return {
    businessType: {
      isActive: true,
      deletedAt: null,
      menuMode: {
        in: [BusinessMenuMode.OWN_CATEGORIES, BusinessMenuMode.SHARED_CATALOG],
      },
    },
  };
}

export function orderWhereForVertical(
  vertical?: MerchantVertical,
): Prisma.OrderWhereInput | undefined {
  const business = businessWhereForVertical(vertical);
  if (!business) return undefined;
  return { business };
}
