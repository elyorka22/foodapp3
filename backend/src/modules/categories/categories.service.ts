import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { UserRole } from '@prisma/client';
import {
  isRestaurantKind,
  usesShopOwnedCategories,
} from '../../common/utils/business-kind.util';
import { userBusinessId } from '../../domain/business/business-id.util';
import { PrismaService } from '../../prisma/prisma.service';
import { JwtPayload } from '../../common/decorators/current-user.decorator';
import { resolveBusinessId } from '../../domain/business/business-id.util';
import { DishCategoriesService } from '../dish-categories/dish-categories.service';
import { UpdateCategoryDto } from './dto/update-category.dto';

/** Store product categories — preferred scope is shared per BusinessType. */
@Injectable()
export class CategoriesService {
  constructor(
    private prisma: PrismaService,
    private dishCategories: DishCategoriesService,
  ) {}

  findByBusiness(businessId: string, includeInactive = false) {
    return this.prisma.productCategory.findMany({
      where: {
        businessId,
        deletedAt: null,
        ...(!includeInactive && { isActive: true }),
      },
      orderBy: { sortOrder: 'asc' },
      include: { _count: { select: { products: { where: { deletedAt: null } } } } },
    });
  }

  /** Type-scoped shared catalog (businessTypeId set, businessId null). */
  async findByBusinessType(
    opts: { businessTypeId?: string; typeSlug?: string },
    includeInactive = false,
  ) {
    const typeId = await this.resolveBusinessTypeId(opts);
    return this.prisma.productCategory.findMany({
      where: {
        businessTypeId: typeId,
        businessId: null,
        deletedAt: null,
        ...(!includeInactive && { isActive: true }),
      },
      orderBy: { sortOrder: 'asc' },
      include: { _count: { select: { products: { where: { deletedAt: null } } } } },
    });
  }

  /** @deprecated use findByBusiness */
  findByRestaurant(restaurantId: string, includeInactive = false) {
    return this.findByBusiness(restaurantId, includeInactive);
  }

  /** Restaurants → global dish categories; stores → type-scoped product categories. */
  async findForBusinessMenu(businessId: string, includeInactive = false) {
    const business = await this.prisma.business.findFirst({
      where: { id: businessId, deletedAt: null },
      include: { businessType: true },
    });
    if (!business) throw new NotFoundException('Business not found');

    if (isRestaurantKind(business)) {
      // The control switch hides a category from the customer carousel only.
      // A restaurant still picks any dish category when it builds its menu.
      return this.dishCategories.findAllAdmin();
    }

    if (usesShopOwnedCategories(business)) {
      return this.findByBusiness(businessId, includeInactive);
    }

    if (!business.businessTypeId) {
      return [];
    }

    return this.findByBusinessType(
      { businessTypeId: business.businessTypeId },
      includeInactive,
    );
  }

  async create(
    data: {
      businessTypeId?: string;
      type?: string;
      businessId?: string;
      restaurantId?: string;
      name: string;
      slug: string;
      description?: string;
      icon?: string;
      imageUrl?: string;
      imageScale?: number;
      imagePositionX?: number;
      imagePositionY?: number;
      sortOrder?: number;
    },
    user: JwtPayload,
  ) {
    if (user.role === UserRole.BUSINESS) {
      return this.createForLocalShop(data, user);
    }

    this.assertAdminOnly(user);

    let businessTypeId =
      data.businessTypeId?.trim() ||
      (data.type?.trim()
        ? await this.resolveBusinessTypeId({ typeSlug: data.type.trim() })
        : null);

    // Legacy: resolve type from a store when only businessId is sent.
    if (!businessTypeId) {
      const businessId = resolveBusinessId({
        businessId: data.businessId,
        restaurantId: data.restaurantId,
      });
      if (businessId) {
        const business = await this.prisma.business.findFirst({
          where: { id: businessId, deletedAt: null },
          include: { businessType: true },
        });
        if (!business) throw new NotFoundException('Business not found');
        if (isRestaurantKind(business)) {
          throw new BadRequestException(
            'Restaurants use global dish categories — select one when creating a menu item',
          );
        }
        if (!business.businessTypeId) {
          throw new BadRequestException('Business has no business type');
        }
        businessTypeId = business.businessTypeId;
      }
    }

    if (!businessTypeId) {
      throw new BadRequestException('businessTypeId or type is required');
    }

    await this.assertStoreBusinessType(businessTypeId);
    await this.assertNotLocalType(businessTypeId);

    return this.prisma.productCategory.create({
      data: {
        businessTypeId,
        businessId: null,
        name: data.name,
        slug: data.slug,
        description: data.description,
        icon: data.icon,
        imageUrl: data.imageUrl,
        imageScale: data.imageScale ?? 100,
        imagePositionX: data.imagePositionX ?? 50,
        imagePositionY: data.imagePositionY ?? 50,
        sortOrder: data.sortOrder ?? 0,
      },
    });
  }

  async update(id: string, dto: UpdateCategoryDto, user: JwtPayload) {
    const category = await this.prisma.productCategory.findFirst({
      where: { id, deletedAt: null },
    });
    if (!category) throw new NotFoundException('Product category not found');
    await this.assertCanManageCategory(category, user);
    return this.prisma.productCategory.update({ where: { id }, data: dto });
  }

  async softDelete(id: string, user: JwtPayload) {
    const category = await this.prisma.productCategory.findFirst({
      where: { id, deletedAt: null },
    });
    if (!category) throw new NotFoundException('Product category not found');
    await this.assertCanManageCategory(category, user);
    return this.prisma.productCategory.update({
      where: { id },
      data: { deletedAt: new Date(), isActive: false },
    });
  }

  private async createForLocalShop(
    data: {
      businessId?: string;
      restaurantId?: string;
      name: string;
      slug: string;
      description?: string;
      icon?: string;
      imageUrl?: string;
      imageScale?: number;
      imagePositionX?: number;
      imagePositionY?: number;
      sortOrder?: number;
    },
    user: JwtPayload,
  ) {
    const businessId = userBusinessId(user);
    if (!businessId) {
      throw new ForbiddenException('Business account is not linked to a shop');
    }

    const business = await this.prisma.business.findFirst({
      where: { id: businessId, deletedAt: null },
      include: { businessType: true },
    });
    if (!business) throw new NotFoundException('Business not found');
    if (!usesShopOwnedCategories(business)) {
      throw new ForbiddenException(
        'Only a local shop can create its own categories',
      );
    }

    const slug = data.slug.trim();
    const existing = await this.prisma.productCategory.findFirst({
      where: { businessId, slug, deletedAt: null },
    });
    if (existing) {
      throw new BadRequestException('Category slug already exists in this shop');
    }

    return this.prisma.productCategory.create({
      data: {
        businessId,
        businessTypeId: null,
        name: data.name,
        slug,
        description: data.description,
        icon: data.icon,
        imageUrl: data.imageUrl,
        imageScale: data.imageScale ?? 100,
        imagePositionX: data.imagePositionX ?? 50,
        imagePositionY: data.imagePositionY ?? 50,
        sortOrder: data.sortOrder ?? 0,
      },
    });
  }

  private async assertCanManageCategory(
    category: { businessId: string | null; businessTypeId: string | null },
    user: JwtPayload,
  ) {
    if (user.role === UserRole.SUPER_ADMIN || user.role === UserRole.MANAGER) {
      if (category.businessId) {
        const business = await this.prisma.business.findFirst({
          where: { id: category.businessId, deletedAt: null },
          include: { businessType: true },
        });
        if (business && usesShopOwnedCategories(business)) {
          throw new ForbiddenException(
            'Local shop categories are managed by the shop',
          );
        }
      }
      if (category.businessTypeId) {
        await this.assertNotLocalType(category.businessTypeId);
      }
      return;
    }

    if (user.role !== UserRole.BUSINESS) {
      throw new ForbiddenException('Only the shop can manage this category');
    }
    const businessId = userBusinessId(user);
    if (!businessId || category.businessId !== businessId) {
      throw new ForbiddenException('Only the shop can manage this category');
    }
  }

  private async assertNotLocalType(businessTypeId: string) {
    const type = await this.prisma.businessType.findFirst({
      where: { id: businessTypeId, deletedAt: null },
    });
    if (!type) throw new NotFoundException('Business type not found');
    if ((type.slug ?? '').toLowerCase() === 'local') {
      throw new BadRequestException(
        'Local shops create their own categories in the business app',
      );
    }
  }

  private async resolveBusinessTypeId(opts: {
    businessTypeId?: string;
    typeSlug?: string;
  }): Promise<string> {
    if (opts.businessTypeId?.trim()) {
      const type = await this.prisma.businessType.findFirst({
        where: { id: opts.businessTypeId.trim(), deletedAt: null },
      });
      if (!type) throw new NotFoundException('Business type not found');
      return type.id;
    }
    const slug = opts.typeSlug?.trim();
    if (!slug) {
      throw new BadRequestException('businessTypeId or type is required');
    }
    const type = await this.prisma.businessType.findFirst({
      where: { slug, deletedAt: null },
    });
    if (!type) throw new NotFoundException('Business type not found');
    return type.id;
  }

  private async assertStoreBusinessType(businessTypeId: string) {
    const type = await this.prisma.businessType.findFirst({
      where: { id: businessTypeId, deletedAt: null },
    });
    if (!type) throw new NotFoundException('Business type not found');
    if (type.menuMode === 'GLOBAL_DISH' || type.slug === 'restaurant') {
      throw new BadRequestException(
        'Restaurants use global dish categories — POST /dish-categories',
      );
    }
  }

  private assertAdminOnly(user: JwtPayload) {
    if (user.role === UserRole.SUPER_ADMIN || user.role === UserRole.MANAGER) {
      return;
    }
    throw new ForbiddenException(
      'Only admin can manage shared store categories',
    );
  }
}
