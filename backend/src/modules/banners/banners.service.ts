import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { businessWhereForCity } from '../../common/utils/city-scope.util';
import { PrismaService } from '../../prisma/prisma.service';
import { resolveBannerFraming } from '../../common/utils/image-framing.util';
import { AuditService } from '../audit/audit.service';
import { SettingsService } from '../settings/settings.service';
import { JwtPayload } from '../../common/decorators/current-user.decorator';
import { CreateBannerDto } from './dto/create-banner.dto';
import { UpdateBannerDto } from './dto/update-banner.dto';

@Injectable()
export class BannersService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
    private settings: SettingsService,
  ) {}

  private async ensureCity(cityId: string) {
    const city = await this.prisma.city.findFirst({
      where: { id: cityId, deletedAt: null },
    });
    if (!city) throw new BadRequestException('Shaharni tanlang');
    return city;
  }

  private async resolveBusinessLink(businessId: string, cityId: string) {
    const cityFilter = businessWhereForCity({ cityId });
    const business = await this.prisma.business.findFirst({
      where: {
        id: businessId,
        deletedAt: null,
        ...(cityFilter ?? {}),
      },
      select: {
        id: true,
        slug: true,
        businessType: { select: { menuMode: true } },
      },
    });
    if (!business) {
      throw new BadRequestException('Bu shaharda bunday do‘kon yoki restoran yo‘q');
    }
    const slug = business.slug?.trim() || business.id;
    if (business.businessType?.menuMode === 'GLOBAL_DISH') {
      return `/restaurants/${slug}`;
    }
    return `/shops/${slug}`;
  }

  private async mapBanner<T extends {
    imageScale?: number | null;
    imagePositionX?: number | null;
    imagePositionY?: number | null;
  }>(row: T) {
    const defaults = await this.settings.getImageFramingDefaults();
    const framing = resolveBannerFraming(row, defaults);
    return { ...row, ...framing };
  }

  async findActive(citySlug?: string) {
    const now = new Date();
    const city = await this.prisma.city.findFirst({
      where: citySlug?.trim()
        ? { slug: citySlug.trim(), deletedAt: null }
        : { isDefault: true, deletedAt: null },
    });
    if (!city) return [];
    const rows = await this.prisma.banner.findMany({
      where: {
        cityId: city.id,
        isActive: true,
        deletedAt: null,
        OR: [{ startsAt: null }, { startsAt: { lte: now } }],
        AND: [{ OR: [{ endsAt: null }, { endsAt: { gte: now } }] }],
      },
      include: {
        business: { select: { id: true, slug: true } },
      },
      orderBy: { sortOrder: 'asc' },
    });
    const defaults = await this.settings.getImageFramingDefaults();
    return rows.map((row) => {
      const storedLink = row.linkUrl?.trim() || '';
      const linkUrl = storedLink || (row.placement === 'HOME_SIDE_TOP' ? '/booking' : null);
      return {
        ...row,
        ...resolveBannerFraming(row, defaults),
        linkUrl,
        restaurantId: row.businessId,
      };
    });
  }

  findAllAdmin() {
    return this.prisma.banner.findMany({
      where: { deletedAt: null },
      orderBy: { sortOrder: 'asc' },
      include: { city: { select: { id: true, name: true } } },
    });
  }

  async create(dto: CreateBannerDto, user?: JwtPayload) {
    if (!dto.cityId) throw new BadRequestException('Shaharni tanlang');
    await this.ensureCity(dto.cityId);
    let linkUrl = dto.link?.trim() || null;
    if (dto.linkBusinessId) {
      linkUrl = await this.resolveBusinessLink(dto.linkBusinessId, dto.cityId);
    }

    const banner = await this.prisma.banner.create({
      data: {
        city: { connect: { id: dto.cityId } },
        title: dto.title?.trim() ?? '',
        description: dto.description?.trim() || null,
        imageUrl: dto.imageUrl,
        linkUrl,
        placement: dto.placement ?? 'HERO',
        sortOrder: dto.sortOrder ?? 0,
        isActive: dto.isActive ?? true,
        businessId: dto.restaurantId,
        imageScale: dto.imageScale ?? null,
        imagePositionX: dto.imagePositionX ?? null,
        imagePositionY: dto.imagePositionY ?? null,
      },
    });
    await this.audit.log({
      userId: user?.sub,
      action: 'create',
      entity: 'banner',
      entityId: banner.id,
      metadata: { title: banner.title },
    });
    return this.mapBanner(banner);
  }

  async update(id: string, dto: UpdateBannerDto, user?: JwtPayload) {
    const banner = await this.prisma.banner.findFirst({
      where: { id, deletedAt: null },
    });
    if (!banner) throw new NotFoundException('Banner not found');

    const data: Prisma.BannerUpdateInput = {};
    if (dto.title !== undefined) data.title = dto.title.trim();
    if (dto.description !== undefined) data.description = dto.description.trim() || null;
    if (dto.placement !== undefined) data.placement = dto.placement;
    if (dto.imageUrl !== undefined) data.imageUrl = dto.imageUrl;
    if (dto.sortOrder !== undefined) data.sortOrder = dto.sortOrder;
    if (dto.isActive !== undefined) data.isActive = dto.isActive;
    if (dto.imageScale !== undefined) data.imageScale = dto.imageScale;
    if (dto.imagePositionX !== undefined) data.imagePositionX = dto.imagePositionX;
    if (dto.imagePositionY !== undefined) data.imagePositionY = dto.imagePositionY;
    if (dto.cityId !== undefined) {
      await this.ensureCity(dto.cityId);
      data.city = { connect: { id: dto.cityId } };
    }
    const cityId = dto.cityId ?? banner.cityId;
    if (dto.restaurantId !== undefined) {
      data.business = dto.restaurantId
        ? { connect: { id: dto.restaurantId } }
        : { disconnect: true };
    }
    if (dto.linkBusinessId) {
      data.linkUrl = await this.resolveBusinessLink(dto.linkBusinessId, cityId);
    } else if (dto.link !== undefined) {
      data.linkUrl = dto.link?.trim() || null;
    }

    const updated = await this.prisma.banner.update({ where: { id }, data });
    await this.audit.log({
      userId: user?.sub,
      action: 'update',
      entity: 'banner',
      entityId: id,
      metadata: dto,
    });
    return this.mapBanner(updated);
  }

  async softDelete(id: string, user?: JwtPayload) {
    const existing = await this.prisma.banner.findFirst({
      where: { id, deletedAt: null },
    });
    if (!existing) throw new NotFoundException('Banner not found');

    const deleted = await this.prisma.banner.update({
      where: { id },
      data: { deletedAt: new Date(), isActive: false },
    });
    await this.audit.log({
      userId: user?.sub,
      action: 'delete',
      entity: 'banner',
      entityId: id,
    });
    return deleted;
  }

  async reorder(orderedIds: string[]) {
    await Promise.all(
      orderedIds.map((id, index) =>
        this.prisma.banner.update({
          where: { id },
          data: { sortOrder: index },
        }),
      ),
    );
    return this.findAllAdmin();
  }
}
