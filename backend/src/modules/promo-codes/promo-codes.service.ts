import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { OrderStatus, PromoCodeType, Prisma } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { SettingsService } from '../settings/settings.service';
import { normalizePhone } from '../../common/utils/phone.util';
import { CreatePromoCodeDto } from './dto/create-promo-code.dto';
import { AutoDiscountDto, ValidatePromoDto } from './dto/validate-promo.dto';
import { isHappyHourNow, moneyOff } from './cart-offers';

type TxClient = Prisma.TransactionClient;

@Injectable()
export class PromoCodesService {
  constructor(
    private prisma: PrismaService,
    private settings: SettingsService,
  ) {}

  findAll() {
    return this.prisma.promoCode.findMany({ orderBy: { createdAt: 'desc' } });
  }

  findById(id: string) {
    return this.prisma.promoCode.findUnique({
      where: { id },
      include: { usages: { take: 20, orderBy: { createdAt: 'desc' } } },
    });
  }

  create(dto: CreatePromoCodeDto) {
    return this.prisma.promoCode.create({
      data: {
        code: dto.code.trim().toUpperCase(),
        type: dto.type,
        value: dto.value,
        minimumOrderAmount: dto.minimumOrderAmount,
        maximumDiscount: dto.maximumDiscount,
        usageLimit: dto.usageLimit,
        oncePerCustomer: dto.oncePerCustomer ?? true,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : undefined,
        expiresAt: dto.expiresAt ? new Date(dto.expiresAt) : undefined,
        isActive: dto.isActive ?? true,
      },
    });
  }

  update(id: string, dto: Partial<CreatePromoCodeDto>) {
    const data: Prisma.PromoCodeUpdateInput = {};
    if (dto.code) data.code = dto.code.trim().toUpperCase();
    if (dto.type) data.type = dto.type;
    if (dto.value !== undefined) data.value = dto.value;
    if (dto.minimumOrderAmount !== undefined) data.minimumOrderAmount = dto.minimumOrderAmount;
    if (dto.maximumDiscount !== undefined) data.maximumDiscount = dto.maximumDiscount;
    if (dto.usageLimit !== undefined) data.usageLimit = dto.usageLimit;
    if (dto.oncePerCustomer !== undefined) data.oncePerCustomer = dto.oncePerCustomer;
    if (dto.startsAt !== undefined) data.startsAt = dto.startsAt ? new Date(dto.startsAt) : null;
    if (dto.expiresAt !== undefined) data.expiresAt = dto.expiresAt ? new Date(dto.expiresAt) : null;
    if (dto.isActive !== undefined) data.isActive = dto.isActive;
    return this.prisma.promoCode.update({ where: { id }, data });
  }

  remove(id: string) {
    return this.prisma.promoCode.update({
      where: { id },
      data: { isActive: false },
    });
  }

  private computeDiscount(
    promo: { type: PromoCodeType; value: Prisma.Decimal; maximumDiscount?: Prisma.Decimal | null },
    subtotal: number,
  ) {
    let discount =
      promo.type === PromoCodeType.FIXED
        ? Number(promo.value)
        : (subtotal * Number(promo.value)) / 100;
    if (promo.maximumDiscount) {
      discount = Math.min(discount, Number(promo.maximumDiscount));
    }
    return Math.min(discount, subtotal);
  }

  private checkPromoEligibility(
    promo: {
      isActive: boolean;
      startsAt: Date | null;
      expiresAt: Date | null;
      usageLimit: number | null;
      usageCount: number;
      minimumOrderAmount: Prisma.Decimal | null;
      type: PromoCodeType;
      value: Prisma.Decimal;
      maximumDiscount: Prisma.Decimal | null;
    },
    subtotal: number,
  ) {
    const now = new Date();
    if (!promo.isActive) {
      return { valid: false as const, message: 'Promo code not found', discount: 0 };
    }
    if (promo.startsAt && promo.startsAt > now) {
      return { valid: false as const, message: 'Promo code not yet active', discount: 0 };
    }
    if (promo.expiresAt && promo.expiresAt < now) {
      return { valid: false as const, message: 'Promo code expired', discount: 0 };
    }
    if (promo.usageLimit !== null && promo.usageCount >= promo.usageLimit) {
      return { valid: false as const, message: 'Promo code usage limit reached', discount: 0 };
    }
    if (promo.minimumOrderAmount && subtotal < Number(promo.minimumOrderAmount)) {
      return {
        valid: false as const,
        message: `Minimum order ${Number(promo.minimumOrderAmount)} UZS required`,
        discount: 0,
      };
    }
    const discount = this.computeDiscount(promo, subtotal);
    return { valid: true as const, message: 'Promo applied', discount };
  }

  async validate(dto: ValidatePromoDto) {
    const promo = await this.prisma.promoCode.findFirst({
      where: { code: dto.code.trim().toUpperCase(), isActive: true },
    });
    if (!promo) {
      return { valid: false, message: 'Promo code not found', discount: 0 };
    }
    const result = this.checkPromoEligibility(promo, dto.subtotal);
    if (!result.valid) return result;
    const phone = dto.phone ? normalizePhone(dto.phone) : '';
    if (phone && (await this.customerAlreadyUsed(promo.id, phone, promo.oncePerCustomer))) {
      return { valid: false, message: 'Bu promo kod sizda allaqachon ishlatilgan', discount: 0 };
    }
    return {
      valid: true,
      message: result.message,
      discount: result.discount,
      promoCodeId: promo.id,
      code: promo.code,
      type: promo.type,
    };
  }

  /** Atomic promo reservation inside an order transaction. */
  async applyInTransaction(
    tx: TxClient,
    promoCode: string,
    subtotal: number,
    orderId: string,
    customerId: string | undefined,
    phone?: string,
  ): Promise<{ discountAmount: number; promoCodeId: string }> {
    const promo = await tx.promoCode.findFirst({
      where: { code: promoCode.trim().toUpperCase(), isActive: true },
    });
    if (!promo) {
      throw new BadRequestException('Invalid promo code');
    }

    const check = this.checkPromoEligibility(promo, subtotal);
    if (!check.valid) {
      throw new BadRequestException(check.message ?? 'Invalid promo code');
    }
    const normalizedPhone = phone ? normalizePhone(phone) : '';
    if (
      normalizedPhone &&
      (await this.customerAlreadyUsed(promo.id, normalizedPhone, promo.oncePerCustomer, tx))
    ) {
      throw new BadRequestException('Bu promo kod sizda allaqachon ishlatilgan');
    }

    const updated = await tx.promoCode.updateMany({
      where: {
        id: promo.id,
        isActive: true,
        AND: [
          { usageCount: promo.usageCount },
          ...(promo.usageLimit != null ? [{ usageCount: { lt: promo.usageLimit } }] : []),
        ],
      },
      data: { usageCount: { increment: 1 } },
    });

    if (updated.count !== 1) {
      throw new BadRequestException('Promo code usage limit reached');
    }

    await tx.promoCodeUsage.create({
      data: {
        promoCodeId: promo.id,
        orderId,
        customerId,
        discountAmount: check.discount,
      },
    });

    return { discountAmount: check.discount, promoCodeId: promo.id };
  }

  async applyToOrder(
    promoCodeId: string,
    orderId: string,
    customerId: string | undefined,
    discountAmount: number,
  ) {
    const promo = await this.prisma.promoCode.findUnique({ where: { id: promoCodeId } });
    if (!promo) throw new NotFoundException('Promo code not found');

    await this.prisma.$transaction(async (tx) => {
      const updated = await tx.promoCode.updateMany({
        where: {
          id: promoCodeId,
          isActive: true,
          AND: [
            { usageCount: promo.usageCount },
            ...(promo.usageLimit != null ? [{ usageCount: { lt: promo.usageLimit } }] : []),
          ],
        },
        data: { usageCount: { increment: 1 } },
      });
      if (updated.count !== 1) {
        throw new BadRequestException('Promo code usage limit reached');
      }
      await tx.promoCodeUsage.create({
        data: { promoCodeId, orderId, customerId, discountAmount },
      });
    });
  }

  async previewAuto(dto: AutoDiscountDto) {
    const phone = dto.phone ? normalizePhone(dto.phone) : '';
    const auto = await this.autoDiscount(phone, dto.subtotal);
    const admin = await this.settings.getAdminSettings();
    const freeDelivery =
      admin.free_delivery_threshold > 0 && dto.subtotal >= admin.free_delivery_threshold;
    return {
      discount: auto.amount,
      label: auto.label,
      freeDelivery,
    };
  }

  async autoDiscount(
    phone: string,
    subtotal: number,
    tx?: TxClient,
    exceptOrderId?: string,
  ): Promise<{ amount: number; label: string }> {
    const admin = await this.settings.getAdminSettings();
    if (admin.first_order_enabled && admin.first_order_value > 0 && phone) {
      const first = await this.isFirstOrder(phone, tx, exceptOrderId);
      if (first) {
        return {
          amount: moneyOff(admin.first_order_type, admin.first_order_value, subtotal),
          label: 'Birinchi buyurtma',
        };
      }
    }
    if (
      admin.happy_hour_enabled &&
      admin.happy_hour_percent > 0 &&
      isHappyHourNow(admin.happy_hour_start, admin.happy_hour_end)
    ) {
      return {
        amount: moneyOff('PERCENTAGE', admin.happy_hour_percent, subtotal),
        label: 'Baxtli soat',
      };
    }
    return { amount: 0, label: '' };
  }

  private async isFirstOrder(phone: string, tx?: TxClient, exceptOrderId?: string) {
    const db = tx ?? this.prisma;
    const count = await db.order.count({
      where: {
        ...(exceptOrderId ? { id: { not: exceptOrderId } } : {}),
        status: { not: OrderStatus.CANCELLED },
        guestOrder: { phone },
      },
    });
    return count === 0;
  }

  private async customerAlreadyUsed(
    promoCodeId: string,
    phone: string,
    oncePerCustomer: boolean,
    tx?: TxClient,
  ) {
    if (!oncePerCustomer || !phone) return false;
    const db = tx ?? this.prisma;
    const used = await db.promoCodeUsage.count({
      where: {
        promoCodeId,
        order: { guestOrder: { phone } },
      },
    });
    return used > 0;
  }
}
