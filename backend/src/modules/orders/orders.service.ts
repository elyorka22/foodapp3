import {
  BadRequestException,
  Injectable,
  NotFoundException,
  ForbiddenException,
} from '@nestjs/common';
import { OrderStatus, Prisma, BusinessApprovalStatus, UserRole } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { SettingsService } from '../settings/settings.service';
import { OrdersGateway } from './orders.gateway';
import { AdminNotificationsService } from '../admin-notifications/admin-notifications.service';
import { PromoCodesService } from '../promo-codes/promo-codes.service';
import { LoyaltyService } from '../growth/loyalty.service';
import { RestaurantScheduleService } from '../restaurants/restaurant-schedule.service';
import { userBusinessId } from '../../domain/business/business-id.util';
import { orderWhereForVertical } from '../../domain/business/merchant-vertical';
import { CreateGuestOrderDto } from './dto/create-guest-order.dto';
import { UpdateOrderStatusDto } from './dto/update-order-status.dto';
import { OrdersQueryDto } from './dto/orders-query.dto';
import {
  generateOrderNumber,
  generateTrackingToken,
} from '../../common/utils/order-number.util';
import { DeliveryPricingService } from '../../domain/delivery/delivery-pricing.service';
import { DeliveryQuoteDto } from './dto/delivery-quote.dto';
import { normalizePhone } from '../../common/utils/phone.util';
import { paginate, paginatedResponse } from '../../common/dto/pagination.dto';
import { JwtPayload } from '../../common/decorators/current-user.decorator';
import { CustomersService } from '../customers/customers.service';
import { NotificationService } from '../notifications/notifications.service';
import { hideCustomerPhone } from './hide-customer-phone';
import { PushNotificationHooks } from '../notifications/push/push-notification.hooks';
import { ORDER_STATUS_TO_CUSTOMER_TEMPLATE } from '../notifications/constants/order-status-notification.map';

const STATUS_FLOW: Record<OrderStatus, OrderStatus[]> = {
  PENDING: [OrderStatus.ACCEPTED, OrderStatus.CANCELLED],
  ACCEPTED: [OrderStatus.PREPARING, OrderStatus.CANCELLED],
  PREPARING: [OrderStatus.CANCELLED],
  COURIER_ASSIGNED: [OrderStatus.ARRIVED_AT_RESTAURANT, OrderStatus.CANCELLED],
  ARRIVED_AT_RESTAURANT: [OrderStatus.PICKED_UP, OrderStatus.CANCELLED],
  PICKED_UP: [OrderStatus.DELIVERING],
  DELIVERING: [OrderStatus.DELIVERED],
  DELIVERED: [],
  CANCELLED: [],
};

@Injectable()
export class OrdersService {
  constructor(
    private prisma: PrismaService,
    private settings: SettingsService,
    private gateway: OrdersGateway,
    private adminNotifications: AdminNotificationsService,
    private promoCodes: PromoCodesService,
    private loyalty: LoyaltyService,
    private schedule: RestaurantScheduleService,
    private customers: CustomersService,
    private notifications: NotificationService,
    private pushHooks: PushNotificationHooks,
    private deliveryPricing: DeliveryPricingService,
  ) {}

  async quoteDelivery(dto: DeliveryQuoteDto) {
    const branch = await this.resolveBranch(dto.restaurantId, dto.branchId);
    return this.deliveryPricing.quote({
      restaurant: {
        latitude: Number(branch.latitude),
        longitude: Number(branch.longitude),
      },
      customer: { latitude: dto.latitude, longitude: dto.longitude },
      cityId: branch.cityId,
      businessId: dto.restaurantId,
      branchId: branch.id,
    });
  }

  private async resolveBranch(restaurantId: string, branchId?: string) {
    const branch = branchId
      ? await this.prisma.businessBranch.findFirst({
          where: { id: branchId, businessId: restaurantId, isActive: true, deletedAt: null },
        })
      : await this.prisma.businessBranch.findFirst({
          where: { businessId: restaurantId, isActive: true, deletedAt: null },
          orderBy: [{ isPrimary: 'desc' }, { createdAt: 'asc' }],
        });
    if (!branch) {
      throw new BadRequestException(
        'Restaurant location is not configured. Admin must set coordinates.',
      );
    }
    return branch;
  }

  async createGuestOrder(dto: CreateGuestOrderDto) {
    const restaurant = await this.prisma.business.findFirst({
      where: {
        id: dto.restaurantId,
        isActive: true,
        deletedAt: null,
        approvalStatus: BusinessApprovalStatus.APPROVED,
      },
      include: { branches: { where: { isActive: true }, take: 1 } },
    });
    if (!restaurant) throw new NotFoundException('Restaurant not found or not approved');

    const isOpen = await this.schedule.isOpen(dto.restaurantId);
    if (!isOpen) {
      throw new BadRequestException('Restaurant is currently closed');
    }

    const productIds = [...new Set(dto.items.map((i) => i.productId))];
    const branch = await this.resolveBranch(dto.restaurantId, dto.branchId);

    const ownedProducts = await this.prisma.product.findMany({
      where: {
        id: { in: productIds },
        businessId: dto.restaurantId,
        isAvailable: true,
        deletedAt: null,
        OR: [{ branchId: null }, { branchId: branch.id }],
      },
      include: { sizes: { orderBy: { sortOrder: 'asc' } } },
    });

    const offerRows = await this.prisma.businessProductOffer.findMany({
      where: {
        businessId: dto.restaurantId,
        productId: { in: productIds },
        deletedAt: null,
        isListed: true,
        isAvailable: true,
        price: { not: null },
        product: {
          deletedAt: null,
          businessId: null,
        },
      },
      include: { product: { include: { sizes: { orderBy: { sortOrder: 'asc' } } } } },
    });

    type PricedSize = { id: string; label: string; price: number; detail: string | null };
    type PricedProduct = {
      id: string;
      name: string;
      description: string | null;
      price: number;
      sizes: PricedSize[];
    };
    const pricedById = new Map<string, PricedProduct>();
    for (const p of ownedProducts) {
      pricedById.set(p.id, {
        id: p.id,
        name: p.name,
        description: p.description ?? null,
        price: Number(p.price),
        sizes: p.sizes.map((size) => ({
          id: size.id,
          label: size.label,
          price: Number(size.price),
          detail: size.detail,
        })),
      });
    }
    for (const offer of offerRows) {
      if (pricedById.has(offer.productId)) continue;
      pricedById.set(offer.productId, {
        id: offer.product.id,
        name: offer.product.name,
        description: offer.product.description ?? null,
        price: Number(offer.price),
        sizes: offer.product.sizes.map((size) => ({
          id: size.id,
          label: size.label,
          price: Number(size.price),
          detail: size.detail,
        })),
      });
    }
    if (pricedById.size !== productIds.length) {
      throw new BadRequestException('Some products are unavailable');
    }

    const isPickup = dto.fulfillment === 'pickup';
    const branchLat = Number(branch.latitude);
    const branchLng = Number(branch.longitude);

    let dist: number;
    let deliveryFee: number;
    let restaurantLat: number;
    let restaurantLng: number;
    let customerLat: number;
    let customerLng: number;

    if (isPickup) {
      dist = 0;
      deliveryFee = 0;
      restaurantLat = branchLat;
      restaurantLng = branchLng;
      customerLat = branchLat;
      customerLng = branchLng;
    } else {
      const quote = await this.deliveryPricing.quote({
        restaurant: {
          latitude: branchLat,
          longitude: branchLng,
        },
        customer: { latitude: dto.latitude, longitude: dto.longitude },
        cityId: branch.cityId,
        businessId: dto.restaurantId,
        branchId: branch.id,
      });
      dist = quote.distanceKm;
      deliveryFee = quote.deliveryFee;
      restaurantLat = quote.restaurantLatitude;
      restaurantLng = quote.restaurantLongitude;
      customerLat = quote.customerLatitude;
      customerLng = quote.customerLongitude;
    }

    let subtotal = 0;
    const orderItems: Prisma.OrderItemCreateWithoutOrderInput[] = [];

    for (const item of dto.items) {
      const product = pricedById.get(item.productId)!;
      let price = product.price;
      let name = product.name;
      let description = product.description;
      if (product.sizes.length >= 2) {
        const size = product.sizes.find((row) => row.id === item.sizeId);
        if (!size) throw new BadRequestException('Choose a size');
        price = size.price;
        name = `${product.name}, ${size.label}`;
        if (size.detail) {
          description = description ? `${description} · ${size.detail}` : size.detail;
        }
      } else if (item.sizeId) {
        throw new BadRequestException('This dish has no sizes');
      }
      const lineSubtotal = price * item.quantity;
      subtotal += lineSubtotal;
      orderItems.push({
        product: { connect: { id: product.id } },
        name,
        description: description ?? null,
        price,
        quantity: item.quantity,
        subtotal: lineSubtotal,
      });
    }

    if (!isPickup) {
      const admin = await this.settings.getAdminSettings();
      if (admin.free_delivery_threshold > 0 && subtotal >= admin.free_delivery_threshold) {
        deliveryFee = 0;
      }
    }

    const phone = normalizePhone(dto.phone);
    let customerId: string | undefined;
    const linkedCustomer = await this.prisma.customer.findFirst({
      where: { phone, deletedAt: null },
    });
    if (linkedCustomer) {
      customerId = linkedCustomer.id;
    }
    if (dto.customerId) {
      if (dto.customerId !== customerId) {
        throw new BadRequestException('Customer id does not match phone number');
      }
      await this.customers.assertCustomerCanOrder(dto.customerId);
    }

    const note = dto.comment?.trim() || null;
    const orderNumber = generateOrderNumber();
    const trackingToken = generateTrackingToken();
    const deliveryAddress = isPickup
      ? dto.deliveryAddress?.trim() || 'Olib ketish'
      : dto.deliveryAddress?.trim() ||
        `GPS: ${dto.latitude}, ${dto.longitude}`;

    const order = await this.prisma.$transaction(async (tx) => {
      let discountAmount = 0;
      let promoCodeId: string | undefined;

      const guestOrder = await tx.guestOrder.create({
        data: {
          phone,
          customerId,
          deviceId: dto.deviceId?.trim() || null,
          deliveryAddress,
          latitude: customerLat,
          longitude: customerLng,
          comment: isPickup
            ? [note, 'Fulfillment: pickup'].filter(Boolean).join(' · ') || 'Fulfillment: pickup'
            : note,
        },
      });

      const created = await tx.order.create({
        data: {
          orderNumber,
          trackingToken,
          businessId: dto.restaurantId,
          branchId: branch.id,
          guestOrderId: guestOrder.id,
          subtotal,
          deliveryFee,
          discountAmount: 0,
          commissionAmount: 0,
          total: subtotal + deliveryFee,
          distanceKm: dist,
          restaurantLatitude: restaurantLat,
          restaurantLongitude: restaurantLng,
          customerLatitude: customerLat,
          customerLongitude: customerLng,
          items: { create: orderItems },
          payment: {
            create: { amount: subtotal + deliveryFee, method: 'CASH', status: 'PENDING' },
          },
          address: {
            create: {
              line1: deliveryAddress,
              latitude: dto.latitude,
              longitude: dto.longitude,
              notes: note,
            },
          },
        },
      });

      if (dto.promoCode?.trim()) {
        const promo = await this.promoCodes.applyInTransaction(
          tx,
          dto.promoCode,
          subtotal,
          created.id,
          customerId,
          phone,
        );
        discountAmount = promo.discountAmount;
        promoCodeId = promo.promoCodeId;
      } else {
        const auto = await this.promoCodes.autoDiscount(phone, subtotal, tx, created.id);
        discountAmount = auto.amount;
      }

      const netSubtotal = subtotal - discountAmount;
      const commissionRate = Number(restaurant.commissionRate) / 100;
      const commissionAmount = netSubtotal * commissionRate;
      const total = netSubtotal + deliveryFee;

      return tx.order.update({
        where: { id: created.id },
        data: {
          discountAmount,
          promoCodeId,
          commissionAmount,
          total,
          payment: { update: { amount: total } },
        },
        include: {
          items: true,
          guestOrder: true,
          business: { select: { id: true, name: true, slug: true } },
        },
      });
    });

    await this.recordStatusChange(order.id, OrderStatus.PENDING, undefined, 'Order placed');

    const payload = this.serializeOrder(order);
    this.gateway.emitBusinessOrder(order.businessId, payload);
    this.gateway.emitOrderUpdate(order.trackingToken, payload);

    const notification = await this.adminNotifications.notifyNewOrder({
      id: order.id,
      orderNumber: order.orderNumber,
      restaurant: order.business,
    });
    this.gateway.emitAdminEvent('notification', notification);

    await this.notifications.notifyManagersNewOrder({
      id: order.id,
      orderNumber: order.orderNumber,
      businessName: order.business?.name,
    });

    await this.notifications.notifyBusinessStaffNewOrder({
      businessId: order.businessId,
      orderId: order.id,
      orderNumber: order.orderNumber,
      businessName: order.business?.name,
    });

    if (dto.deviceId?.trim()) {
      await this.notifications.linkDevicePhone(dto.deviceId.trim(), phone);
    }

    return {
      order: payload,
      trackingUrl: `/track/${order.trackingToken}`,
    };
  }

  async findByTrackingToken(token: string) {
    const order = await this.prisma.order.findFirst({
      where: { trackingToken: token, deletedAt: null },
      include: {
        items: true,
        guestOrder: true,
        business: { select: { name: true, phone: true } },
        courier: {
          include: { user: { select: { fullName: true, phone: true } } },
        },
      },
    });
    if (!order) throw new NotFoundException('Order not found');
    return this.serializeOrder(order);
  }

  async findOneById(id: string, user: JwtPayload) {
    const where: Prisma.OrderWhereInput = { id, deletedAt: null };

    if (user.role === UserRole.BUSINESS) {
      if (!userBusinessId(user)) throw new ForbiddenException();
      where.businessId = user.businessId;
    }

    if (user.role === UserRole.COURIER) {
      const courier = await this.prisma.courier.findFirst({ where: { userId: user.sub } });
      if (courier) {
        where.AND = [
          {
            OR: [
              { courierId: courier.id },
              {
                courierId: null,
                status: OrderStatus.PREPARING,
                courierRequestedAt: { not: null },
              },
            ],
          },
        ];
      }
    }

    const order = await this.prisma.order.findFirst({
      where,
      include: {
        items: true,
        guestOrder: { include: { customer: true } },
        business: { select: { id: true, name: true } },
        branch: true,
        courier: { include: { user: { select: { fullName: true, phone: true } } } },
        assignment: true,
        address: true,
        payment: true,
        transactions: true,
      },
    });
    if (!order) throw new NotFoundException('Order not found');
    return this.forBusinessViewer(user, this.serializeOrder(order));
  }

  async findAll(query: OrdersQueryDto, user: JwtPayload) {
    const { skip, take } = paginate(query.page, query.limit);
    const where: Prisma.OrderWhereInput = { deletedAt: null };

    if (user.role === UserRole.BUSINESS) {
      if (!userBusinessId(user)) throw new ForbiddenException();
      where.businessId = userBusinessId(user)!;
    } else if (query.restaurantId || query.businessId) {
      where.businessId = query.businessId ?? query.restaurantId;
    }

    if (user.role === UserRole.COURIER) {
      const courier = await this.prisma.courier.findFirst({ where: { userId: user.sub } });
      if (courier) where.courierId = courier.id;
    }

    if (query.statusGroup === 'active') {
      where.status = {
        in: [
          OrderStatus.PENDING,
          OrderStatus.ACCEPTED,
          OrderStatus.PREPARING,
          OrderStatus.COURIER_ASSIGNED,
          OrderStatus.ARRIVED_AT_RESTAURANT,
          OrderStatus.PICKED_UP,
          OrderStatus.DELIVERING,
        ],
      };
    } else if (query.statusGroup === 'cancelled') {
      where.status = OrderStatus.CANCELLED;
    } else if (query.statusGroup === 'pending') {
      where.status = OrderStatus.PENDING;
    } else if (query.statusGroup === 'history') {
      where.status = { not: OrderStatus.PENDING };
    } else if (query.statusGroup === 'open') {
      where.courierRequestedAt = null;
      where.status = {
        in: [OrderStatus.PENDING, OrderStatus.ACCEPTED, OrderStatus.PREPARING],
      };
    } else if (query.statusGroup === 'closed') {
      where.OR = [
        { courierRequestedAt: { not: null } },
        {
          status: {
            notIn: [
              OrderStatus.PENDING,
              OrderStatus.ACCEPTED,
              OrderStatus.PREPARING,
            ],
          },
        },
      ];
    } else if (query.status) {
      where.status = query.status;
    }

    const and: Prisma.OrderWhereInput[] = [];
    if (query.dateFrom) and.push({ createdAt: { gte: new Date(query.dateFrom) } });
    if (query.dateTo) and.push({ createdAt: { lte: new Date(query.dateTo) } });
    const verticalFilter = orderWhereForVertical(query.vertical);
    if (verticalFilter) and.push(verticalFilter);
    const businessTypeSlug = query.businessType?.trim();
    if (businessTypeSlug) {
      and.push({
        business: {
          businessType: { slug: businessTypeSlug, isActive: true, deletedAt: null },
        },
      });
    }
    if (and.length) where.AND = and;

    if (query.search?.trim()) {
      const q = query.search.trim();
      const matches: Prisma.OrderWhereInput[] = [
        { orderNumber: { contains: q, mode: 'insensitive' } },
        { business: { name: { contains: q, mode: 'insensitive' } } },
      ];
      if (user.role !== UserRole.BUSINESS) {
        matches.push({ guestOrder: { phone: { contains: q, mode: 'insensitive' } } });
      }
      where.OR = matches;
    }

    const [data, total] = await Promise.all([
      this.prisma.order.findMany({
        where,
        skip,
        take,
        orderBy: { createdAt: 'desc' },
        include: {
          items: true,
          guestOrder: { include: { customer: true } },
          business: {
            select: {
              name: true,
              businessType: { select: { id: true, name: true, slug: true } },
            },
          },
          courier: { include: { user: { select: { fullName: true } } } },
          assignment: true,
        },
      }),
      this.prisma.order.count({ where }),
    ]);

    const grouped = await this.prisma.order.groupBy({
      by: ['status'],
      where,
      _count: { id: true },
      _sum: { total: true },
    });
    let active = 0;
    let delivered = 0;
    let cancelled = 0;
    let amount = 0;
    for (const row of grouped) {
      const count = row._count.id;
      amount += Number(row._sum.total ?? 0);
      if (row.status === OrderStatus.DELIVERED) delivered += count;
      else if (row.status === OrderStatus.CANCELLED) cancelled += count;
      else active += count;
    }

    const rows = data.map((o) => this.forBusinessViewer(user, this.serializeOrder(o)));

    return {
      ...paginatedResponse(
        rows,
        total,
        query.page ?? 1,
        query.limit ?? 20,
      ),
      summary: { total, active, delivered, cancelled, amount },
    };
  }

  async updateStatus(orderId: string, dto: UpdateOrderStatusDto, user: JwtPayload) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, deletedAt: null },
    });
    if (!order) throw new NotFoundException('Order not found');

    await this.assertCanUpdateOrder(order, user);
    const allowed = STATUS_FLOW[order.status];
    if (!allowed.includes(dto.status)) {
      throw new BadRequestException(`Cannot transition from ${order.status} to ${dto.status}`);
    }

    const updateData: Prisma.OrderUpdateInput = { status: dto.status };

    if (dto.status === OrderStatus.ACCEPTED) {
      updateData.acceptedAt = new Date();
    }
    if (dto.estimatedMinutes != null) {
      updateData.estimatedMinutes = dto.estimatedMinutes;
    }
    if (dto.status === OrderStatus.DELIVERED) {
      updateData.deliveredAt = new Date();
    }
    if (dto.status === OrderStatus.CANCELLED) {
      updateData.cancelReason = dto.cancelReason;
      updateData.courierRequestedAt = null;
      updateData.courier = { disconnect: true };
    }

    if (dto.status === OrderStatus.COURIER_ASSIGNED && dto.courierId) {
      await this.assignCourier(order.id, dto.courierId, user.sub, dto.cancelReason);
      const refreshed = await this.prisma.order.findFirst({
        where: { id: orderId },
        include: {
          items: true,
          guestOrder: true,
          business: { select: { name: true } },
          courier: { include: { user: { select: { fullName: true } } } },
        },
      });
      const payload = this.serializeOrder(refreshed!);
      this.gateway.emitOrderUpdate(refreshed!.trackingToken, payload);
      this.gateway.emitAdminOrderUpdate(payload);
      return this.forBusinessViewer(user, payload);
    }

    const updated = await this.prisma.order.update({
      where: { id: orderId },
      data: updateData,
      include: {
        items: true,
        guestOrder: true,
        business: { select: { name: true } },
        courier: { include: { user: { select: { fullName: true } } } },
      },
    });

    await this.recordStatusChange(
      orderId,
      dto.status,
      user.sub,
      dto.cancelReason ?? undefined,
    );

    if (dto.status === OrderStatus.DELIVERED && updated.deliveredAt) {
      await this.finalizeCourierDelivery(orderId, updated.deliveredAt);
    }

    if (dto.status === OrderStatus.DELIVERED) {
      await this.loyalty.onOrderDelivered(orderId);
    }

    const payload = this.serializeOrder(updated);
    this.gateway.emitOrderUpdate(updated.trackingToken, payload);
    this.gateway.emitBusinessOrder(updated.businessId, payload);
    this.gateway.emitAdminOrderUpdate(payload);

    await this.emitOrderStatusNotifications(updated, dto.status);

    return this.forBusinessViewer(user, payload);
  }

  private async emitOrderStatusNotifications(
    order: {
      id: string;
      orderNumber: string;
      trackingToken?: string;
      status: OrderStatus;
      guestOrder?: {
        customerId: string | null;
        phone?: string;
        deviceId?: string | null;
      } | null;
      courier?: { userId: string } | { user?: { id: string } } | null;
      business?: { name: string | null } | null;
    },
    status: OrderStatus,
  ) {
    const templateCode = ORDER_STATUS_TO_CUSTOMER_TEMPLATE[status];
    const customerId = order.guestOrder?.customerId;
    const guestPhone = order.guestOrder?.phone;
    const guestDeviceId = order.guestOrder?.deviceId ?? undefined;
    const orderMeta = {
      orderId: order.id,
      orderNumber: order.orderNumber,
      trackingToken: order.trackingToken,
      status,
      businessName: order.business?.name,
      guestPhone,
      guestDeviceId,
    };

    if (customerId && templateCode) {
      await this.notifications.notifyCustomerOrderStatus({
        customerId,
        templateCode,
        metadata: orderMeta,
      });
    } else if (guestPhone && templateCode) {
      await this.notifications.notifyGuestOrderPush({
        phone: guestPhone,
        deviceId: guestDeviceId,
        templateCode,
        metadata: orderMeta,
      });
    }

    const courierUserId =
      order.courier && 'userId' in order.courier
        ? order.courier.userId
        : order.courier?.user?.id;
    if (status === OrderStatus.COURIER_ASSIGNED && courierUserId) {
      await this.notifications.notifyCourierAssigned({
        courierUserId,
        orderId: order.id,
        orderNumber: order.orderNumber,
      });
    }

    if (status === OrderStatus.CANCELLED && courierUserId) {
      await this.pushHooks.courierOrderCancelled({
        courierUserId,
        orderId: order.id,
        orderNumber: order.orderNumber,
      });
    }

    if (status === OrderStatus.DELIVERED) {
      const notification = await this.adminNotifications.notifyOrderDelivered({
        id: order.id,
        orderNumber: order.orderNumber,
        businessName: order.business?.name,
      });
      this.gateway.emitAdminEvent('notification', notification);
    }
  }

  async getStatusHistory(orderId: string, user: JwtPayload) {
    await this.findOneById(orderId, user);
    return this.prisma.orderStatusHistory.findMany({
      where: { orderId },
      orderBy: { createdAt: 'asc' },
      include: {
        changedBy: { select: { id: true, fullName: true, role: true } },
      },
    });
  }

  async assignCourierByManager(
    orderId: string,
    courierId: string,
    assignedBy?: string,
    note?: string,
  ) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, deletedAt: null },
      select: { courierId: true },
    });
    if (!order) throw new NotFoundException('Order not found');
    if (!order.courierId) {
      throw new BadRequestException(
        'Couriers accept orders from the pool — managers can only reassign an assigned courier',
      );
    }
    return this.reassignCourier(orderId, courierId, assignedBy, note);
  }

  async reassignCourier(
    orderId: string,
    courierId: string,
    assignedBy?: string,
    note?: string,
  ) {
    return this.assignCourier(orderId, courierId, assignedBy, note, {
      requireOnline: false,
      allowReassign: true,
    });
  }

  async removeCourier(orderId: string, removedBy?: string, note?: string) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, deletedAt: null },
      include: {
        courier: { select: { userId: true } },
      },
    });
    if (!order) throw new NotFoundException('Order not found');
    if (!order.courierId) {
      throw new BadRequestException('Order has no assigned courier');
    }

    const previousCourierUserId = order.courier?.userId;

    const removableStatuses: OrderStatus[] = [
      OrderStatus.PREPARING,
      OrderStatus.COURIER_ASSIGNED,
    ];
    if (!removableStatuses.includes(order.status)) {
      throw new BadRequestException(
        `Cannot remove courier while order is ${order.status}`,
      );
    }

    await this.prisma.$transaction([
      this.prisma.courierAssignment.deleteMany({ where: { orderId } }),
      this.prisma.order.update({
        where: { id: orderId },
        data: {
          courierId: null,
          status: OrderStatus.PREPARING,
        },
      }),
    ]);

    await this.recordStatusChange(
      orderId,
      OrderStatus.PREPARING,
      removedBy,
      note ?? 'Courier removed',
    );

    if (previousCourierUserId) {
      await this.pushHooks.courierUnassigned({
        courierUserId: previousCourierUserId,
        orderId: order.id,
        orderNumber: order.orderNumber,
      });
    }

    const payload = await this.emitOrderPayload(orderId);
    await this.renotifyCourierPoolIfOpen(orderId);
    return payload;
  }

  private async renotifyCourierPoolIfOpen(orderId: string) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, deletedAt: null },
      select: {
        id: true,
        orderNumber: true,
        courierId: true,
        courierRequestedAt: true,
        status: true,
      },
    });
    if (
      order &&
      !order.courierId &&
      order.courierRequestedAt &&
      order.status === OrderStatus.PREPARING
    ) {
      await this.notifications.notifyCouriersPoolOrder({
        id: order.id,
        orderNumber: order.orderNumber,
      });
    }
  }

  private async emitOrderPayload(orderId: string) {
    const updated = await this.prisma.order.findUnique({
      where: { id: orderId },
      include: {
        items: true,
        guestOrder: true,
        business: { select: { name: true } },
        courier: {
          include: { user: { select: { id: true, fullName: true, phone: true } } },
        },
        assignment: true,
      },
    });
    if (!updated) throw new NotFoundException('Order not found');
    const payload = this.serializeOrder(updated);
    this.gateway.emitOrderUpdate(updated.trackingToken, payload);
    this.gateway.emitBusinessOrder(updated.businessId, payload);
    this.gateway.emitAdminOrderUpdate(payload);
    return payload;
  }

  async assignCourier(
    orderId: string,
    courierId: string,
    assignedBy?: string,
    note?: string,
    options: { requireOnline?: boolean; allowReassign?: boolean } = {},
  ) {
    const { requireOnline = false, allowReassign = false } = options;
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, deletedAt: null },
      include: {
        branch: true,
        courier: { select: { id: true, userId: true } },
      },
    });
    if (!order) throw new NotFoundException('Order not found');

    if (
      order.courierId &&
      order.courierId !== courierId &&
      !allowReassign
    ) {
      throw new BadRequestException('Order already assigned to another courier');
    }

    const allowedStatuses: OrderStatus[] = [
      OrderStatus.PREPARING,
      OrderStatus.COURIER_ASSIGNED,
    ];
    if (!allowedStatuses.includes(order.status)) {
      throw new BadRequestException(
        `Cannot assign courier while order is ${order.status}`,
      );
    }

    const courier = await this.prisma.courier.findFirst({
      where: {
        id: courierId,
        deletedAt: null,
        ...(requireOnline ? { isOnline: true } : {}),
      },
    });
    if (!courier) {
      throw new BadRequestException(
        requireOnline ? 'Courier not available (must be online)' : 'Courier not found',
      );
    }

    const previousCourierUserId =
      order.courierId &&
      order.courierId !== courierId &&
      order.courier?.userId
        ? order.courier.userId
        : null;

    const courierFee = Number(order.deliveryFee);
    const dist = Number(order.distanceKm ?? 0);

    const statusChanged = order.status !== OrderStatus.COURIER_ASSIGNED;
    const isPoolClaim = !allowReassign && !order.courierId;
    const acceptedAt = requireOnline || isPoolClaim ? new Date() : null;

    await this.prisma.$transaction(async (tx) => {
      if (!allowReassign && !order.courierId) {
        const claimed = await tx.order.updateMany({
          where: {
            id: orderId,
            deletedAt: null,
            courierId: null,
            status: { in: allowedStatuses },
          },
          data: {
            courierId,
            status: OrderStatus.COURIER_ASSIGNED,
          },
        });
        if (claimed.count === 0) {
          throw new BadRequestException(
            'Order already assigned to another courier',
          );
        }
      } else {
        await tx.order.update({
          where: { id: orderId },
          data: {
            courierId,
            status: OrderStatus.COURIER_ASSIGNED,
          },
        });
      }

      await tx.courierAssignment.upsert({
        where: { orderId },
        create: {
          orderId,
          courierId,
          assignedBy,
          courierFee,
          distanceKm: dist,
          acceptedAt,
        },
        update: {
          courierId,
          assignedBy,
          courierFee,
          acceptedAt: allowReassign ? null : acceptedAt,
        },
      });
    });

    if (statusChanged || allowReassign) {
      await this.recordStatusChange(
        orderId,
        OrderStatus.COURIER_ASSIGNED,
        assignedBy,
        note ?? (allowReassign ? 'Courier reassigned' : 'Courier assigned'),
      );
    }

    this.gateway.emitCourierAssignment(courierId, { orderId, courierFee });

    const updated = await this.prisma.order.findUnique({
      where: { id: orderId },
      include: {
        items: true,
        guestOrder: true,
        business: { select: { name: true } },
        courier: { select: { userId: true } },
      },
    });
    const payload = this.serializeOrder(updated!);
    this.gateway.emitOrderUpdate(updated!.trackingToken, payload);
    this.gateway.emitAdminOrderUpdate(payload);
    if (statusChanged || allowReassign) {
      await this.emitOrderStatusNotifications(updated!, OrderStatus.COURIER_ASSIGNED);
    }
    if (previousCourierUserId) {
      await this.pushHooks.courierUnassigned({
        courierUserId: previousCourierUserId,
        orderId: order.id,
        orderNumber: order.orderNumber,
      });
    }
    return payload;
  }

  async requestCourier(orderId: string, user: JwtPayload) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, deletedAt: null },
      include: {
        business: { select: { name: true } },
        guestOrder: true,
      },
    });
    if (!order) throw new NotFoundException('Order not found');

    if (user.role === UserRole.BUSINESS && userBusinessId(user) !== order.businessId) {
      throw new ForbiddenException();
    }

    if (order.status !== OrderStatus.PREPARING) {
      throw new BadRequestException('Courier can only be requested while order is PREPARING');
    }
    if (order.courierId) {
      throw new BadRequestException('Order already has a courier');
    }
    if (order.courierRequestedAt) {
      return this.forBusinessViewer(user, await this.emitOrderPayload(orderId));
    }

    await this.prisma.order.update({
      where: { id: orderId },
      data: { courierRequestedAt: new Date() },
    });

    await this.recordStatusChange(
      orderId,
      OrderStatus.PREPARING,
      user.sub,
      'Restaurant requested courier',
    );

    await this.notifications.notifyCouriersPoolOrder({
      id: order.id,
      orderNumber: order.orderNumber,
    });

    return this.forBusinessViewer(user, await this.emitOrderPayload(orderId));
  }

  async acceptOrderAsCourier(orderId: string, userId: string) {
    const courier = await this.prisma.courier.findFirst({ where: { userId } });
    if (!courier) throw new ForbiddenException();

    const order = await this.prisma.order.findFirst({
      where: {
        id: orderId,
        deletedAt: null,
        status: { in: [OrderStatus.PREPARING, OrderStatus.COURIER_ASSIGNED] },
        OR: [{ courierId: null }, { courierId: courier.id }],
      },
      include: { guestOrder: true },
    });
    if (!order) throw new NotFoundException('Order not available');

    if (!order.courierId && !order.courierRequestedAt) {
      throw new BadRequestException('Restaurant has not requested a courier yet');
    }

    if (order.courierId === courier.id) {
      await this.prisma.courierAssignment.update({
        where: { orderId },
        data: { acceptedAt: new Date() },
      });

      return this.emitOrderPayload(orderId);
    }

    return this.assignCourier(orderId, courier.id, userId, 'Courier accepted', {
      requireOnline: false,
      allowReassign: false,
    });
  }

  private async assertCanUpdateOrder(
    order: { id: string; businessId: string; courierId: string | null },
    user: JwtPayload,
  ) {
    if (user.role === UserRole.SUPER_ADMIN || user.role === UserRole.MANAGER) return;
    if (
      user.role === UserRole.BUSINESS &&
      userBusinessId(user) === order.businessId
    ) {
      return;
    }
    if (user.role === UserRole.COURIER) {
      const courier = await this.prisma.courier.findFirst({ where: { userId: user.sub } });
      if (!courier || order.courierId !== courier.id) {
        throw new ForbiddenException('Courier can only update assigned orders');
      }
      return;
    }
    throw new ForbiddenException('Insufficient permissions');
  }

  private recordStatusChange(
    orderId: string,
    status: OrderStatus,
    changedByUserId?: string,
    note?: string,
  ) {
    return this.prisma.orderStatusHistory.create({
      data: { orderId, status, changedByUserId, note },
    });
  }

  private serializeCourier(courier: unknown) {
    if (!courier || typeof courier !== 'object') return courier ?? null;
    const c = courier as Record<string, unknown>;
    const user = c.user as Record<string, unknown> | undefined;
    return {
      id: c.id,
      userId: c.userId,
      name: user?.fullName ?? null,
      phone: user?.phone ?? null,
      user: user
        ? {
            id: user.id,
            fullName: user.fullName,
            phone: user.phone,
          }
        : null,
    };
  }

  private serializeGuestOrder(guestOrder: Record<string, unknown> | null | undefined) {
    if (!guestOrder) return guestOrder;
    return {
      ...guestOrder,
      latitude: Number(guestOrder.latitude),
      longitude: Number(guestOrder.longitude),
    };
  }

  private serializeAddress(address: Record<string, unknown> | null | undefined) {
    if (!address) return address;
    return {
      ...address,
      latitude: Number(address.latitude),
      longitude: Number(address.longitude),
    };
  }

  /** Marks assignment delivered and syncs courier lifetime stats (idempotent). */
  private async finalizeCourierDelivery(orderId: string, deliveredAt: Date) {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, deletedAt: null },
      select: {
        courierId: true,
        deliveryFee: true,
        assignment: { select: { deliveredAt: true, courierFee: true } },
      },
    });
    if (!order?.courierId) return;

    const assignment = order.assignment;
    if (assignment?.deliveredAt) return;

    const courierFee = Number(order.deliveryFee ?? 0);

    await this.prisma.$transaction(async (tx) => {
      if (assignment) {
        await tx.courierAssignment.update({
          where: { orderId },
          data: { deliveredAt },
        });
      }

      await tx.courier.update({
        where: { id: order.courierId! },
        data: {
          totalDeliveries: { increment: 1 },
          totalEarnings: { increment: courierFee },
        },
      });
    });
  }

  private forBusinessViewer(user: JwtPayload, payload: unknown) {
    if (user.role === UserRole.BUSINESS) return hideCustomerPhone(payload);
    return payload;
  }

  private serializeOrder(order: Record<string, unknown>) {
    const guestOrder = order.guestOrder as Record<string, unknown> | undefined;
    const address = order.address as Record<string, unknown> | undefined;
    return {
      id: order.id,
      orderNumber: order.orderNumber,
      trackingToken: order.trackingToken,
      status: order.status,
      subtotal: Number(order.subtotal),
      deliveryFee: Number(order.deliveryFee),
      discountAmount: Number((order as { discountAmount?: unknown }).discountAmount ?? 0),
      total: Number(order.total),
      distanceKm: order.distanceKm ? Number(order.distanceKm) : null,
      restaurantLatitude: order.restaurantLatitude
        ? Number(order.restaurantLatitude)
        : null,
      restaurantLongitude: order.restaurantLongitude
        ? Number(order.restaurantLongitude)
        : null,
      customerLatitude: order.customerLatitude
        ? Number(order.customerLatitude)
        : null,
      customerLongitude: order.customerLongitude
        ? Number(order.customerLongitude)
        : null,
      createdAt: order.createdAt,
      estimatedMinutes: order.estimatedMinutes ?? null,
      courierRequestedAt: order.courierRequestedAt ?? null,
      deliveredAt: order.deliveredAt,
      items: Array.isArray(order.items)
        ? (order.items as Record<string, unknown>[]).map((item) => ({
            ...item,
            price: Number(item.price),
            subtotal: Number(item.subtotal),
          }))
        : order.items,
      guestOrder: this.serializeGuestOrder(guestOrder),
      restaurant: order.business,
      courier: this.serializeCourier(order.courier),
      assignment: order.assignment,
      address: this.serializeAddress(address),
      payment: order.payment,
      transactions: order.transactions,
    };
  }
}
