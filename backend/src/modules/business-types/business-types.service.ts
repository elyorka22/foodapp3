import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { CreateBusinessTypeDto } from './dto/create-business-type.dto';
import { UpdateBusinessTypeDto } from './dto/update-business-type.dto';
import { resolveSlugForCreate, resolveSlugForUpdate } from '../../common/utils/slug.util';
import { kindFromMenuMode } from '../../common/utils/business-kind.util';

@Injectable()
export class BusinessTypesService {
  constructor(private prisma: PrismaService) {}

  findAllPublic() {
    return this.prisma.businessType.findMany({
      where: { isActive: true, deletedAt: null },
      orderBy: { sortOrder: 'asc' },
    });
  }

  findAllAdmin() {
    return this.prisma.businessType.findMany({
      where: { deletedAt: null },
      orderBy: { sortOrder: 'asc' },
    });
  }

  async findBySlug(slug: string) {
    const row = await this.prisma.businessType.findFirst({
      where: { slug, isActive: true, deletedAt: null },
    });
    if (!row) throw new NotFoundException('Business type not found');
    return row;
  }

  private async isBusinessTypeSlugTaken(slug: string, excludeId?: string): Promise<boolean> {
    const row = await this.prisma.businessType.findFirst({
      where: {
        slug,
        deletedAt: null,
        ...(excludeId ? { id: { not: excludeId } } : {}),
      },
      select: { id: true },
    });
    return !!row;
  }

  async create(dto: CreateBusinessTypeDto) {
    const slug = await resolveSlugForCreate({
      name: dto.name,
      slug: dto.slug,
      isTaken: (s) => this.isBusinessTypeSlugTaken(s),
    });
    const catalogMode =
      dto.catalogMode === 'CONTACT' ? 'CATALOG' : (dto.catalogMode ?? 'CATALOG');
    if (!dto.menuMode) {
      throw new BadRequestException(
        'menuMode is required: SHARED_CATALOG, OWN_CATEGORIES, or GLOBAL_DISH',
      );
    }
    const menuMode = dto.menuMode;
    const created = await this.prisma.businessType.create({
      data: {
        name: dto.name.trim(),
        slug,
        description: dto.description?.trim(),
        icon: dto.icon?.trim(),
        imageUrl: dto.imageUrl,
        imageScale: dto.imageScale ?? 100,
        imagePositionX: dto.imagePositionX ?? 50,
        imagePositionY: dto.imagePositionY ?? 50,
        allCategoriesImageUrl: dto.allCategoriesImageUrl?.trim() || null,
        allCategoriesImageScale: dto.allCategoriesImageScale ?? 100,
        allCategoriesImagePositionX: dto.allCategoriesImagePositionX ?? 50,
        allCategoriesImagePositionY: dto.allCategoriesImagePositionY ?? 50,
        catalogMode,
        menuMode,
        sortOrder: dto.sortOrder ?? 0,
        homeGridRow: dto.homeGridRow === 2 ? 2 : 1,
        isActive: dto.isActive ?? true,
      },
    });
    await this.closeServiceInEveryCity(created.id);
    return created;
  }

  /// A new service stays off in every city until control turns it on.
  private async closeServiceInEveryCity(businessTypeId: string) {
    const cities = await this.prisma.city.findMany({
      where: { deletedAt: null },
      select: { id: true },
    });
    if (cities.length === 0) return;
    await this.prisma.cityServiceAccess.createMany({
      data: cities.map((city) => ({
        cityId: city.id,
        businessTypeId,
        isEnabled: false,
      })),
      skipDuplicates: true,
    });
  }

  async update(id: string, dto: UpdateBusinessTypeDto) {
    await this.ensure(id);
    const data: Prisma.BusinessTypeUpdateInput = {};
    if (dto.name !== undefined) data.name = dto.name.trim();
    if (dto.slug !== undefined) {
      data.slug = await resolveSlugForUpdate({
        slug: dto.slug,
        isTaken: (s) => this.isBusinessTypeSlugTaken(s, id),
      });
    }
    if (dto.description !== undefined) data.description = dto.description?.trim();
    if (dto.icon !== undefined) data.icon = dto.icon?.trim();
    if (dto.imageUrl !== undefined) data.imageUrl = dto.imageUrl;
    if (dto.imageScale !== undefined) data.imageScale = dto.imageScale;
    if (dto.imagePositionX !== undefined) data.imagePositionX = dto.imagePositionX;
    if (dto.imagePositionY !== undefined) data.imagePositionY = dto.imagePositionY;
    if (dto.allCategoriesImageUrl !== undefined) {
      data.allCategoriesImageUrl = dto.allCategoriesImageUrl.trim() || null;
    }
    if (dto.allCategoriesImageScale !== undefined) {
      data.allCategoriesImageScale = dto.allCategoriesImageScale;
    }
    if (dto.allCategoriesImagePositionX !== undefined) {
      data.allCategoriesImagePositionX = dto.allCategoriesImagePositionX;
    }
    if (dto.allCategoriesImagePositionY !== undefined) {
      data.allCategoriesImagePositionY = dto.allCategoriesImagePositionY;
    }
    if (dto.catalogMode !== undefined) {
      data.catalogMode = dto.catalogMode === 'CONTACT' ? 'CATALOG' : dto.catalogMode;
    }
    if (dto.menuMode !== undefined) data.menuMode = dto.menuMode;
    if (dto.sortOrder !== undefined) data.sortOrder = dto.sortOrder;
    if (dto.homeGridRow !== undefined) {
      data.homeGridRow = dto.homeGridRow === 2 ? 2 : 1;
    }
    if (dto.isActive !== undefined) data.isActive = dto.isActive;
    const updated = await this.prisma.businessType.update({ where: { id }, data });
    // Keep denormalized Business.kind in sync with menuMode (source of truth).
    if (dto.menuMode !== undefined) {
      await this.prisma.business.updateMany({
        where: { businessTypeId: id, deletedAt: null },
        data: { kind: kindFromMenuMode(dto.menuMode) },
      });
    }
    return updated;
  }

  async remove(id: string) {
    await this.ensure(id);
    await this.prisma.businessType.update({
      where: { id },
      data: {
        isActive: false,
        deletedAt: new Date(),
      },
    });
    return { ok: true };
  }

  private async ensure(id: string) {
    const row = await this.prisma.businessType.findFirst({
      where: { id, deletedAt: null },
    });
    if (!row) throw new NotFoundException('Business type not found');
    return row;
  }
}
