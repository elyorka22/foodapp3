import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { AdminSettingsDto } from './dto/admin-settings.dto';
import {
  DEFAULT_IMAGE_FRAMING,
  type ImageFramingDefaults,
  pickImageFramingDefaults,
} from '../../common/utils/image-framing.util';
import {
  DEFAULT_HOME_SERVICE_CARDS,
  normalizeHomeServiceCards,
  type HomeServiceCards,
} from '../../common/utils/home-service-cards.util';

export interface DeliveryPricing {
  baseDeliveryFee: number;
  perKmFee: number;
  maxDeliveryDistance: number;
  courierPricePerKm: number;
  courierMinFee: number;
  /** @deprecated legacy keys — normalized on read */
  baseFee?: number;
  pricePerKm?: number;
  minDeliveryFee?: number;
  roadDistanceFactor?: number;
}

export interface AdminSettings extends ImageFramingDefaults {
  app_name: string;
  home_title: string;
  home_subtitle: string;
  home_restaurants_banner_image_url: string;
  home_restaurants_banner_title: string;
  support_phone: string;
  partnership_phone: string;
  social_instagram_url: string;
  social_youtube_url: string;
  support_email: string;
  min_order_amount: number;
  free_delivery_threshold: number;
  first_order_enabled: boolean;
  first_order_type: 'PERCENTAGE' | 'FIXED';
  first_order_value: number;
  happy_hour_enabled: boolean;
  happy_hour_start: string;
  happy_hour_end: string;
  happy_hour_percent: number;
  default_delivery_fee: number;
  commission_default: number;
  courier_dispatch_mode: 'auto' | 'manager';
  home_service_cards: HomeServiceCards;
}

export interface PublicSettings {
  app_name: string;
  home_title: string;
  home_subtitle: string;
  home_restaurants_banner_image_url: string;
  home_restaurants_banner_title: string;
  banner_default_image_scale: number;
  banner_default_image_position_x: number;
  banner_default_image_position_y: number;
  restaurant_card_default_image_scale: number;
  restaurant_card_default_cover_position_x: number;
  restaurant_card_default_cover_position_y: number;
  social_instagram_url: string;
  social_youtube_url: string;
  partnership_phone: string;
  support_phone: string;
  home_service_cards: HomeServiceCards;
  offers: {
    free_delivery_from: number;
    first_order: { type: 'PERCENTAGE' | 'FIXED'; value: number } | null;
    happy_hour: { start: string; end: string; percent: number } | null;
  };
}

const DEFAULT_PRICING: DeliveryPricing = {
  baseDeliveryFee: 8000,
  perKmFee: 1500,
  maxDeliveryDistance: 10,
  courierPricePerKm: 1500,
  courierMinFee: 5000,
};

const DEFAULT_ADMIN: AdminSettings = {
  ...DEFAULT_IMAGE_FRAMING,
  app_name: 'Food Delivery',
  home_title: 'CHUST',
  home_subtitle: "Shahar bo'ylab yetkazish",
  home_restaurants_banner_image_url: '',
  home_restaurants_banner_title: 'Barcha restoranlar',
  support_phone: '+998901234567',
  partnership_phone: '',
  social_instagram_url: '',
  social_youtube_url: '',
  support_email: 'support@foodapp.local',
  min_order_amount: 30000,
  free_delivery_threshold: 0,
  first_order_enabled: false,
  first_order_type: 'PERCENTAGE',
  first_order_value: 0,
  happy_hour_enabled: false,
  happy_hour_start: '14:00',
  happy_hour_end: '17:00',
  happy_hour_percent: 0,
  default_delivery_fee: 8000,
  commission_default: 10,
  courier_dispatch_mode: 'auto',
  home_service_cards: DEFAULT_HOME_SERVICE_CARDS,
};

@Injectable()
export class SettingsService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async getDeliveryPricing(): Promise<DeliveryPricing> {
    const setting = await this.prisma.setting.findUnique({
      where: { key: 'delivery_pricing' },
    });
    if (!setting?.value) return DEFAULT_PRICING;
    const stored = setting.value as Partial<DeliveryPricing>;
    return {
      ...DEFAULT_PRICING,
      ...stored,
      baseDeliveryFee:
        stored.baseDeliveryFee ?? stored.baseFee ?? DEFAULT_PRICING.baseDeliveryFee,
      perKmFee: stored.perKmFee ?? stored.pricePerKm ?? DEFAULT_PRICING.perKmFee,
      maxDeliveryDistance:
        stored.maxDeliveryDistance ?? DEFAULT_PRICING.maxDeliveryDistance,
    };
  }

  async setDeliveryPricing(data: Partial<DeliveryPricing>) {
    const current = await this.getDeliveryPricing();
    const merged: DeliveryPricing = {
      ...current,
      ...data,
    };

    await this.prisma.setting.upsert({
      where: { key: 'delivery_pricing' },
      create: { key: 'delivery_pricing', value: merged as object, group: 'delivery' },
      update: { value: merged as object },
    });
    return this.getDeliveryPricing();
  }

  async getPublicSettings(): Promise<PublicSettings> {
    const admin = await this.getAdminSettings();
    const framing = pickImageFramingDefaults(admin);
    return {
      app_name: admin.app_name,
      home_title: admin.home_title,
      home_subtitle: admin.home_subtitle,
      home_restaurants_banner_image_url: admin.home_restaurants_banner_image_url ?? '',
      home_restaurants_banner_title:
        admin.home_restaurants_banner_title?.trim() || 'Barcha restoranlar',
      banner_default_image_scale: framing.banner_default_image_scale,
      banner_default_image_position_x: framing.banner_default_image_position_x,
      banner_default_image_position_y: framing.banner_default_image_position_y,
      restaurant_card_default_image_scale: framing.restaurant_card_default_image_scale,
      restaurant_card_default_cover_position_x:
        framing.restaurant_card_default_cover_position_x,
      restaurant_card_default_cover_position_y:
        framing.restaurant_card_default_cover_position_y,
      social_instagram_url: admin.social_instagram_url ?? '',
      social_youtube_url: admin.social_youtube_url ?? '',
      partnership_phone: admin.partnership_phone?.trim() ?? '',
      support_phone: admin.support_phone?.trim() ?? '',
      home_service_cards: admin.home_service_cards,
      offers: {
        free_delivery_from:
          admin.free_delivery_threshold > 0 ? admin.free_delivery_threshold : 0,
        first_order:
          admin.first_order_enabled && admin.first_order_value > 0
            ? { type: admin.first_order_type, value: admin.first_order_value }
            : null,
        happy_hour:
          admin.happy_hour_enabled && admin.happy_hour_percent > 0
            ? {
                start: admin.happy_hour_start,
                end: admin.happy_hour_end,
                percent: admin.happy_hour_percent,
              }
            : null,
      },
    };
  }

  async getImageFramingDefaults(): Promise<ImageFramingDefaults> {
    const admin = await this.getAdminSettings();
    return pickImageFramingDefaults(admin);
  }

  async getAdminSettings(): Promise<AdminSettings> {
    const [adminSetting, pricing, commission] = await Promise.all([
      this.prisma.setting.findUnique({ where: { key: 'admin_settings' } }),
      this.getDeliveryPricing(),
      this.getCommissionDefault(),
    ]);

    const stored = (adminSetting?.value ?? {}) as Partial<AdminSettings>;
    return {
      ...DEFAULT_ADMIN,
      ...stored,
      default_delivery_fee: stored.default_delivery_fee ?? pricing.baseDeliveryFee,
      commission_default: stored.commission_default ?? commission,
      home_service_cards: normalizeHomeServiceCards(stored.home_service_cards),
    };
  }

  async setAdminSettings(dto: AdminSettingsDto, userId?: string): Promise<AdminSettings> {
    const current = await this.getAdminSettings();
    const merged: AdminSettings = {
      ...current,
      ...dto,
      home_service_cards: normalizeHomeServiceCards(
        dto.home_service_cards ?? current.home_service_cards,
      ),
    };

    await this.prisma.setting.upsert({
      where: { key: 'admin_settings' },
      create: { key: 'admin_settings', value: merged as object, group: 'general' },
      update: { value: merged as object },
    });

    if (dto.default_delivery_fee !== undefined) {
      const pricing = await this.getDeliveryPricing();
      await this.setDeliveryPricing({
        ...pricing,
        baseDeliveryFee: dto.default_delivery_fee,
      });
    }

    if (dto.commission_default !== undefined) {
      await this.prisma.setting.upsert({
        where: { key: 'default_commission' },
        create: {
          key: 'default_commission',
          value: { rate: dto.commission_default },
          group: 'payments',
        },
        update: { value: { rate: dto.commission_default } },
      });
    }

    await this.audit.log({
      userId,
      action: 'update',
      entity: 'settings',
      entityId: 'admin_settings',
      metadata: dto,
    });

    return this.getAdminSettings();
  }

  async getCourierDispatchMode(): Promise<'auto' | 'manager'> {
    return 'auto';
  }

  async getCommissionDefault(): Promise<number> {
    const setting = await this.prisma.setting.findUnique({
      where: { key: 'default_commission' },
    });
    return (setting?.value as { rate?: number })?.rate ?? DEFAULT_ADMIN.commission_default;
  }

  async get(key: string) {
    return this.prisma.setting.findUnique({ where: { key } });
  }

  async set(key: string, value: object, group = 'general') {
    return this.prisma.setting.upsert({
      where: { key },
      create: { key, value, group },
      update: { value },
    });
  }
}
