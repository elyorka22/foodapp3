import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { randomInt, timingSafeEqual } from 'crypto';
import * as bcrypt from 'bcrypt';
import {
  CustomerAuthProvider,
  NotificationAccountType,
  OrderStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { BruteForceService } from '../../common/security/brute-force.service';
import { AuditService } from '../audit/audit.service';
import { AdminNotificationsService } from '../admin-notifications/admin-notifications.service';
import { paginate, paginatedResponse } from '../../common/dto/pagination.dto';
import { normalizePhone } from '../../common/utils/phone.util';
import { RegisterCustomerDto } from './dto/register-customer.dto';
import { LoginCustomerDto } from './dto/login-customer.dto';
import { AdminCustomersQueryDto } from './dto/admin-customers-query.dto';
import { CompleteProfileDto } from './dto/complete-profile.dto';
import { CustomerTokenService } from './customer-token.service';
import { SmsService } from './sms.service';
import { RequestOtpDto } from './dto/request-otp.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';
import { SaveFavoriteDto } from './dto/save-favorite.dto';

@Injectable()
export class CustomersService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
    private adminNotifications: AdminNotificationsService,
    private bruteForce: BruteForceService,
    private customerTokens: CustomerTokenService,
    private sms: SmsService,
  ) {}

  async register(dto: RegisterCustomerDto, clientIp: string) {
    const phone = normalizePhone(dto.phone);
    await this.bruteForce.assertNotBlocked('customer-auth', `${clientIp}:${phone}`);

    const existing = await this.prisma.customer.findFirst({
      where: { phone, deletedAt: null },
    });
    if (existing) {
      throw new ConflictException('Phone already registered. Please log in.');
    }

    const passwordHash = dto.password
      ? await bcrypt.hash(dto.password, 12)
      : undefined;

    const customer = await this.prisma.customer.create({
      data: {
        phone,
        fullName: dto.fullName.trim(),
        email: dto.email?.trim() || null,
        authProvider: CustomerAuthProvider.PHONE,
        ...(passwordHash ? { passwordHash } : {}),
      },
      include: { loyalty: true },
    });

    await this.bruteForce.clearFailures('customer-auth', `${clientIp}:${phone}`);
    return this.customerTokens.issueToken(customer);
  }

  async login(dto: LoginCustomerDto, clientIp: string) {
    const phone = normalizePhone(dto.phone);
    const scopeKey = `${clientIp}:${phone}`;
    await this.bruteForce.assertNotBlocked('customer-auth', scopeKey);

    const customer = await this.prisma.customer.findFirst({
      where: { phone, deletedAt: null },
      include: { loyalty: true },
    });
    if (!customer) {
      await this.bruteForce.recordFailure('customer-auth', scopeKey);
      throw new NotFoundException('Account not found. Please register first.');
    }
    if (!customer.isActive) {
      throw new ForbiddenException('Account is blocked. Contact support.');
    }

    if (customer.passwordHash) {
      if (!dto.password) {
        await this.bruteForce.recordFailure('customer-auth', scopeKey);
        throw new UnauthorizedException('Password is required for this account');
      }
      const valid = await bcrypt.compare(dto.password, customer.passwordHash);
      if (!valid) {
        await this.bruteForce.recordFailure('customer-auth', scopeKey);
        throw new UnauthorizedException('Invalid phone or password');
      }
    }

    const updated =
      customer.authProvider === CustomerAuthProvider.LOCAL ||
      customer.authProvider === CustomerAuthProvider.PHONE
        ? customer
        : await this.prisma.customer.update({
            where: { id: customer.id },
            data: { authProvider: customer.authProvider ?? CustomerAuthProvider.LOCAL },
            include: { loyalty: true },
          });

    await this.bruteForce.clearFailures('customer-auth', scopeKey);
    return this.customerTokens.issueToken(updated);
  }

  async requestOtp(dto: RequestOtpDto, clientIp: string) {
    const phone = normalizePhone(dto.phone);
    if (!/^\+998\d{9}$/.test(phone)) {
      throw new BadRequestException('Telefon raqam noto‘g‘ri');
    }

    const scopeKey = `${clientIp}:${phone}`;
    await this.bruteForce.assertNotBlocked('customer-auth', scopeKey);

    const existing = await this.prisma.customer.findFirst({
      where: { phone, deletedAt: null },
    });
    if (existing && !existing.isActive) {
      throw new ForbiddenException('Account is blocked. Contact support.');
    }

    const sentAt = existing?.otpExpiresAt
      ? existing.otpExpiresAt.getTime() - 5 * 60 * 1000
      : 0;
    if (sentAt && Date.now() - sentAt < 60 * 1000) {
      throw new BadRequestException('Kodni qayta yuborish uchun biroz kuting');
    }

    const code = String(randomInt(0, 10000)).padStart(4, '0');
    const otpExpiresAt = new Date(Date.now() + 5 * 60 * 1000);

    const saved = existing
      ? await this.prisma.customer.update({
          where: { id: existing.id },
          data: { otpCode: code, otpExpiresAt, otpVerified: false },
        })
      : await this.prisma.customer.create({
          data: {
            phone,
            fullName: 'Mijoz',
            authProvider: CustomerAuthProvider.PHONE,
            otpCode: code,
            otpExpiresAt,
            otpVerified: false,
          },
        });

    try {
      await this.sms.sendOtp(phone, code);
    } catch (error) {
      await this.prisma.customer.update({
        where: { id: saved.id },
        data: { otpCode: null, otpExpiresAt: null },
      });
      throw error;
    }

    return { ok: true, retryAfterSeconds: 60 };
  }

  async verifyOtp(dto: VerifyOtpDto, clientIp: string) {
    const phone = normalizePhone(dto.phone);
    const scopeKey = `${clientIp}:${phone}`;
    await this.bruteForce.assertNotBlocked('customer-auth', scopeKey);

    const customer = await this.prisma.customer.findFirst({
      where: { phone, deletedAt: null },
      include: { loyalty: true },
    });
    const expired =
      !customer?.otpExpiresAt || customer.otpExpiresAt.getTime() < Date.now();
    const matches =
      customer?.otpCode != null && this.otpCodesMatch(customer.otpCode, dto.code);

    if (!customer || expired || !matches) {
      await this.bruteForce.recordFailure('customer-auth', scopeKey);
      throw new UnauthorizedException('Kod noto‘g‘ri yoki muddati tugagan');
    }
    if (!customer.isActive) {
      throw new ForbiddenException('Account is blocked. Contact support.');
    }

    const nextName = dto.fullName?.trim();
    const updated = await this.prisma.customer.update({
      where: { id: customer.id },
      data: {
        otpVerified: true,
        otpCode: null,
        otpExpiresAt: null,
        authProvider: CustomerAuthProvider.PHONE,
        ...(nextName && (customer.fullName === 'Mijoz' || !customer.fullName.trim())
          ? { fullName: nextName }
          : {}),
      },
      include: { loyalty: true },
    });

    await this.bruteForce.clearFailures('customer-auth', scopeKey);
    return this.customerTokens.issueToken(updated);
  }

  private otpCodesMatch(stored: string, given: string) {
    const left = Buffer.from(stored);
    const right = Buffer.from(given);
    if (left.length !== right.length) return false;
    return timingSafeEqual(left, right);
  }

  async updateName(customerId: string, fullName: string) {
    const name = fullName.trim();
    if (name.length < 2) {
      throw new BadRequestException('Ism kamida 2 harfdan iborat bo‘lishi kerak');
    }
    const customer = await this.prisma.customer.update({
      where: { id: customerId },
      data: { fullName: name },
      include: { loyalty: true },
    });
    return this.customerTokens.issueToken(customer);
  }

  async listFavorites(customerId: string) {
    const rows = await this.prisma.customerFavorite.findMany({
      where: {
        customerId,
        business: { deletedAt: null, isActive: true },
        OR: [{ productId: null }, { product: { deletedAt: null } }],
      },
      orderBy: { createdAt: 'desc' },
      include: {
        product: {
          include: {
            images: { orderBy: [{ isPrimary: 'desc' }, { sortOrder: 'asc' }] },
            offers: { where: { deletedAt: null } },
          },
        },
        business: { select: { id: true, name: true, slug: true, kind: true } },
      },
    });

    return {
      items: rows.map((row) => {
        if (!row.product) {
          return {
            id: row.id,
            productId: null,
            businessId: row.businessId,
            product: null,
            business: row.business,
          };
        }
        const offer = row.product.offers.find((item) => item.businessId === row.businessId);
        const price = offer?.price ?? row.product.price;
        const comparePrice = offer?.comparePrice ?? row.product.comparePrice;
        const listed = offer ? offer.isListed && offer.isAvailable : row.product.isAvailable;
        return {
          id: row.id,
          productId: row.productId,
          businessId: row.businessId,
          product: {
            id: row.product.id,
            name: row.product.name,
            price: price.toString(),
            comparePrice: comparePrice ? comparePrice.toString() : null,
            saleUnit: row.product.saleUnit,
            description: row.product.description,
            imageUrl: row.product.images[0]?.url ?? null,
            isAvailable: listed,
          },
          business: row.business,
        };
      }),
    };
  }

  async addFavorite(customerId: string, dto: SaveFavoriteDto) {
    if (!dto.productId) {
      return this.addPlaceFavorite(customerId, dto.businessId);
    }
    const product = await this.prisma.product.findFirst({
      where: { id: dto.productId, deletedAt: null },
    });
    if (!product) throw new NotFoundException('Mahsulot topilmadi');

    const business = await this.prisma.business.findFirst({
      where: { id: dto.businessId, deletedAt: null, isActive: true },
    });
    if (!business) throw new NotFoundException('Joy topilmadi');

    const saved = await this.prisma.customerFavorite.upsert({
      where: {
        customerId_productId: { customerId, productId: dto.productId },
      },
      create: {
        customerId,
        productId: dto.productId,
        businessId: dto.businessId,
      },
      update: { businessId: dto.businessId },
    });
    return { id: saved.id, productId: saved.productId, businessId: saved.businessId };
  }

  async addPlaceFavorite(customerId: string, businessId: string) {
    const business = await this.prisma.business.findFirst({
      where: { id: businessId, deletedAt: null, isActive: true },
    });
    if (!business) throw new NotFoundException('Joy topilmadi');
    const existing = await this.prisma.customerFavorite.findFirst({
      where: { customerId, businessId, productId: null },
    });
    if (existing) {
      return { id: existing.id, productId: null, businessId };
    }
    const saved = await this.prisma.customerFavorite.create({
      data: { customerId, businessId, productId: null },
    });
    return { id: saved.id, productId: null, businessId: saved.businessId };
  }

  async removeFavorite(customerId: string, productId: string) {
    await this.prisma.customerFavorite.deleteMany({
      where: { customerId, productId },
    });
    return { ok: true };
  }

  async removePlaceFavorite(customerId: string, businessId: string) {
    await this.prisma.customerFavorite.deleteMany({
      where: { customerId, businessId, productId: null },
    });
    return { ok: true };
  }

  async findMe(customerId: string) {
    const customer = await this.prisma.customer.findFirst({
      where: { id: customerId, deletedAt: null },
      include: { loyalty: true },
    });
    if (!customer) throw new NotFoundException('Customer not found');
    return { user: this.customerTokens.serialize(customer) };
  }

  async completeProfile(customerId: string, dto: CompleteProfileDto) {
    const phone = normalizePhone(dto.phone);
    const current = await this.prisma.customer.findFirst({
      where: { id: customerId, deletedAt: null },
      include: { loyalty: true },
    });
    if (!current) throw new NotFoundException('Customer not found');

    if (current.phone === phone) {
      const customer = await this.prisma.customer.update({
        where: { id: current.id },
        data: {
          ...(dto.deliveryAddress && {
            defaultDeliveryAddress: dto.deliveryAddress.trim(),
            defaultLatitude: dto.latitude,
            defaultLongitude: dto.longitude,
          }),
        },
        include: { loyalty: true },
      });
      return this.customerTokens.issueToken(customer);
    }

    let targetId = current.id;

    const other = await this.prisma.customer.findFirst({
      where: { phone, deletedAt: null, NOT: { id: customerId } },
    });

    if (other) {
      targetId = other.id;
      await this.mergeCustomers(targetId, current.id);
    }

    const data: Prisma.CustomerUpdateInput = {
      phone,
      authProvider: CustomerAuthProvider.LOCAL,
      ...(dto.deliveryAddress && {
        defaultDeliveryAddress: dto.deliveryAddress.trim(),
        defaultLatitude: dto.latitude,
        defaultLongitude: dto.longitude,
      }),
    };

    const customer = await this.prisma.customer.update({
      where: { id: targetId },
      data,
      include: { loyalty: true },
    });

    return this.customerTokens.issueToken(customer);
  }

  /** Merge source customer into target; target survives. */
  async mergeCustomers(targetId: string, sourceId: string) {
    if (targetId === sourceId) return;

    const [target, source] = await Promise.all([
      this.prisma.customer.findFirst({ where: { id: targetId, deletedAt: null } }),
      this.prisma.customer.findFirst({ where: { id: sourceId, deletedAt: null } }),
    ]);
    if (!target || !source) return;

    await this.prisma.$transaction(async (tx) => {
      await tx.guestOrder.updateMany({
        where: { customerId: sourceId },
        data: { customerId: targetId },
      });

      if (source.phone) {
        await tx.guestOrder.updateMany({
          where: { phone: source.phone, customerId: null },
          data: { customerId: targetId },
        });
      }

      const patch: Prisma.CustomerUpdateInput = {};
      if (!target.phone && source.phone) patch.phone = source.phone;
      if (!target.email && source.email) patch.email = source.email;
      if (!target.googleId && source.googleId) {
        patch.googleId = source.googleId;
        patch.googlePhotoUrl = source.googlePhotoUrl;
        patch.isGoogleVerified = source.isGoogleVerified;
        patch.lastGoogleLoginAt = source.lastGoogleLoginAt;
      }
      if (Object.keys(patch).length) {
        await tx.customer.update({ where: { id: targetId }, data: patch });
      }

      await tx.customer.update({
        where: { id: sourceId },
        data: {
          deletedAt: new Date(),
          phone: source.phone ? `${source.phone}_merged_${sourceId.slice(0, 8)}` : null,
        },
      });
    });
  }

  async findByIdVerified(id: string, phoneRaw: string) {
    const phone = normalizePhone(phoneRaw);
    const customer = await this.prisma.customer.findFirst({
      where: { id, phone, deletedAt: null },
      include: { loyalty: true },
    });
    if (!customer) {
      throw new UnauthorizedException('Customer not found or phone mismatch');
    }
    return { customer: this.customerTokens.serialize(customer) };
  }

  async findAllAdmin(query: AdminCustomersQueryDto) {
    const { skip, take } = paginate(query.page, query.limit);
    const where: Prisma.CustomerWhereInput = {
      deletedAt: null,
      ...(query.isActive !== undefined && { isActive: query.isActive }),
      ...(query.search && {
        OR: [
          { fullName: { contains: query.search, mode: 'insensitive' } },
          { phone: { contains: query.search, mode: 'insensitive' } },
          { email: { contains: query.search, mode: 'insensitive' } },
        ],
      }),
    };

    const [rows, total] = await Promise.all([
      this.prisma.customer.findMany({
        where,
        skip,
        take,
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.customer.count({ where }),
    ]);

    const statsMap = await this.getCustomerStatsBatch(
      rows.map((c) => ({ id: c.id, phone: c.phone })),
    );
    const data = rows.map((c) => ({
      ...this.customerTokens.serialize(c),
      stats: statsMap.get(c.id) ?? {
        totalOrders: 0,
        completedOrders: 0,
        cancelledOrders: 0,
        totalSpent: 0,
        lastOrderDate: null,
      },
    }));

    return paginatedResponse(data, total, query.page ?? 1, query.limit ?? 20);
  }

  async findAdminById(id: string) {
    const customer = await this.prisma.customer.findFirst({
      where: { id, deletedAt: null },
    });
    if (!customer) throw new NotFoundException('Customer not found');

    const stats = await this.getCustomerStats(id, customer.phone);
    const addresses = await this.getAddresses(id, customer.phone);
    const orders = await this.getOrderHistory(id, customer.phone);

    return {
      customer: this.customerTokens.serialize(customer),
      stats,
      addresses,
      orders,
    };
  }

  async updateStatus(id: string, isActive: boolean, userId?: string) {
    const customer = await this.prisma.customer.findFirst({
      where: { id, deletedAt: null },
    });
    if (!customer) throw new NotFoundException('Customer not found');

    const updated = await this.prisma.customer.update({
      where: { id },
      data: { isActive },
    });

    await this.audit.log({
      userId,
      action: isActive ? 'unblock' : 'block',
      entity: 'customer',
      entityId: id,
    });

    if (!isActive) {
      await this.adminNotifications.notifyCustomerBlocked({
        id,
        name: customer.fullName,
      });
    }

    return { customer: this.customerTokens.serialize(updated) };
  }

  async getHistory(id: string) {
    const customer = await this.prisma.customer.findFirst({
      where: { id, deletedAt: null },
    });
    if (!customer) throw new NotFoundException('Customer not found');

    const stats = await this.getCustomerStats(id, customer.phone);
    const orders = await this.getOrderHistory(id, customer.phone);

    return { stats, orders };
  }

  async deleteCustomerAccount(
    customerId: string,
    meta?: { requestId?: string; source?: string },
  ) {
    const customer = await this.prisma.customer.findFirst({
      where: { id: customerId, deletedAt: null },
    });
    if (!customer) {
      throw new NotFoundException('Customer not found');
    }

    const tag = customerId.slice(0, 8);
    const scrubbedPhone = customer.phone
      ? `${customer.phone}_deleted_${tag}`
      : null;
    const anonymizedPhone = `deleted_${tag}`;

    await this.prisma.$transaction(async (tx) => {
      await tx.guestOrder.updateMany({
        where: { customerId },
        data: {
          customerId: null,
          phone: scrubbedPhone ?? anonymizedPhone,
          deliveryAddress: 'Deleted',
          comment: null,
          deviceId: null,
        },
      });

      if (customer.phone) {
        await tx.guestOrder.updateMany({
          where: { phone: customer.phone, customerId: null },
          data: {
            phone: anonymizedPhone,
            deliveryAddress: 'Deleted',
            comment: null,
            deviceId: null,
          },
        });
      }

      await tx.userDevice.deleteMany({
        where: {
          userId: customerId,
          accountType: NotificationAccountType.CUSTOMER,
        },
      });

      await tx.notificationPreference.deleteMany({
        where: {
          userId: customerId,
          accountType: NotificationAccountType.CUSTOMER,
        },
      });

      await tx.notification.deleteMany({
        where: {
          userId: customerId,
          accountType: NotificationAccountType.CUSTOMER,
        },
      });

      await tx.referral.deleteMany({
        where: {
          OR: [
            { inviterCustomerId: customerId },
            { invitedCustomerId: customerId },
          ],
        },
      });

      await tx.customerLoyalty.deleteMany({ where: { customerId } });

      await tx.promoCodeUsage.updateMany({
        where: { customerId },
        data: { customerId: null },
      });

      await tx.customer.update({
        where: { id: customerId },
        data: {
          deletedAt: new Date(),
          isActive: false,
          phone: scrubbedPhone,
          fullName: 'Deleted User',
          email: null,
          passwordHash: null,
          otpVerified: false,
          otpCode: null,
          otpExpiresAt: null,
          googleId: null,
          googlePhotoUrl: null,
          isGoogleVerified: false,
          lastGoogleLoginAt: null,
          defaultDeliveryAddress: null,
          defaultLatitude: null,
          defaultLongitude: null,
          referralCode: customer.referralCode
            ? `${customer.referralCode}_deleted_${tag}`
            : null,
          authProvider: null,
        },
      });
    });

    await this.audit.log({
      action: 'delete_account',
      entity: 'customer',
      entityId: customerId,
      metadata: meta,
    });

    return { deleted: true };
  }

  async assertCustomerCanOrder(customerId: string) {
    const customer = await this.prisma.customer.findFirst({
      where: { id: customerId, deletedAt: null, isActive: true },
    });
    if (!customer?.phone) {
      throw new BadRequestException(
        'Phone number is required to place orders. Complete your profile first.',
      );
    }
    return customer;
  }

  private orderWhereForCustomer(
    customerId: string,
    phone: string | null,
  ): Prisma.OrderWhereInput {
    const guestOr: Prisma.GuestOrderWhereInput[] = [{ customerId }];
    if (phone) guestOr.push({ phone });
    return {
      deletedAt: null,
      guestOrder: { OR: guestOr },
    };
  }

  private async getCustomerStatsBatch(
    customers: { id: string; phone: string | null }[],
  ): Promise<
    Map<
      string,
      {
        totalOrders: number;
        completedOrders: number;
        cancelledOrders: number;
        totalSpent: number;
        lastOrderDate: Date | null;
      }
    >
  > {
    const result = new Map<
      string,
      {
        totalOrders: number;
        completedOrders: number;
        cancelledOrders: number;
        totalSpent: number;
        lastOrderDate: Date | null;
      }
    >();
    if (!customers.length) return result;

    for (const c of customers) {
      result.set(c.id, {
        totalOrders: 0,
        completedOrders: 0,
        cancelledOrders: 0,
        totalSpent: 0,
        lastOrderDate: null,
      });
    }

    const ids = customers.map((c) => c.id);
    const phones = customers.map((c) => c.phone).filter((p): p is string => !!p);
    const phoneToId = new Map(
      customers.filter((c) => c.phone).map((c) => [c.phone!, c.id]),
    );

    const guestOr: Prisma.GuestOrderWhereInput[] = [{ customerId: { in: ids } }];
    if (phones.length) guestOr.push({ phone: { in: phones } });

    const orders = await this.prisma.order.findMany({
      where: {
        deletedAt: null,
        guestOrder: { OR: guestOr },
      },
      select: {
        status: true,
        total: true,
        createdAt: true,
        guestOrder: { select: { customerId: true, phone: true } },
      },
    });

    for (const order of orders) {
      const g = order.guestOrder;
      const customerId =
        g.customerId && ids.includes(g.customerId)
          ? g.customerId
          : g.phone
            ? phoneToId.get(g.phone)
            : undefined;
      if (!customerId) continue;

      const stats = result.get(customerId)!;
      stats.totalOrders += 1;
      if (order.status === OrderStatus.DELIVERED) {
        stats.completedOrders += 1;
        stats.totalSpent += Number(order.total);
      }
      if (order.status === OrderStatus.CANCELLED) stats.cancelledOrders += 1;
      if (!stats.lastOrderDate || order.createdAt > stats.lastOrderDate) {
        stats.lastOrderDate = order.createdAt;
      }
    }

    return result;
  }

  private async getCustomerStats(customerId: string, phone: string | null) {
    const where = this.orderWhereForCustomer(customerId, phone);

    const [totalOrders, completedOrders, cancelledOrders, spentAgg, lastOrder] =
      await Promise.all([
        this.prisma.order.count({ where }),
        this.prisma.order.count({
          where: { ...where, status: OrderStatus.DELIVERED },
        }),
        this.prisma.order.count({
          where: { ...where, status: OrderStatus.CANCELLED },
        }),
        this.prisma.order.aggregate({
          where: { ...where, status: OrderStatus.DELIVERED },
          _sum: { total: true },
        }),
        this.prisma.order.findFirst({
          where,
          orderBy: { createdAt: 'desc' },
          select: { createdAt: true },
        }),
      ]);

    return {
      totalOrders,
      completedOrders,
      cancelledOrders,
      totalSpent: Number(spentAgg._sum.total ?? 0),
      lastOrderDate: lastOrder?.createdAt ?? null,
    };
  }

  private async getAddresses(customerId: string, phone: string | null) {
    const guestOr: Prisma.GuestOrderWhereInput[] = [{ customerId }];
    if (phone) guestOr.push({ phone });

    const guestOrders = await this.prisma.guestOrder.findMany({
      where: { OR: guestOr },
      select: {
        deliveryAddress: true,
        latitude: true,
        longitude: true,
      },
      distinct: ['deliveryAddress'],
      take: 20,
    });

    return guestOrders.map((g) => ({
      line1: g.deliveryAddress,
      latitude: Number(g.latitude),
      longitude: Number(g.longitude),
    }));
  }

  private async getOrderHistory(customerId: string, phone: string | null) {
    const orders = await this.prisma.order.findMany({
      where: this.orderWhereForCustomer(customerId, phone),
      orderBy: { createdAt: 'desc' },
      take: 50,
      include: {
        business: { select: { name: true } },
        guestOrder: true,
      },
    });

    return orders.map((o) => ({
      id: o.id,
      orderNumber: o.orderNumber,
      status: o.status,
      total: Number(o.total),
      restaurantName: o.business.name,
      createdAt: o.createdAt,
      deliveryAddress: o.guestOrder.deliveryAddress,
    }));
  }
}
