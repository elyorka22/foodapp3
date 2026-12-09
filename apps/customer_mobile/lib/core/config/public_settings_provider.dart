import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';
import '../storage/json_cache.dart';
import '../storage/storage_providers.dart';
import '../utils/home_service_cards.dart';

class PublicSettings {
  const PublicSettings({
    required this.appName,
    required this.homeTitle,
    required this.homeSubtitle,
    this.homeRestaurantsBannerImageUrl = '',
    this.homeRestaurantsBannerTitle = '',
    this.socialInstagramUrl = '',
    this.socialYoutubeUrl = '',
    this.supportPhone = '',
    this.partnershipPhone = '',
    this.homeServiceCards,
    this.freeDeliveryFrom = 0,
    this.firstOrderLabel = '',
    this.happyHourLabel = '',
  });

  final String appName;
  final String homeTitle;
  final String homeSubtitle;
  final String homeRestaurantsBannerImageUrl;
  final String homeRestaurantsBannerTitle;
  final String socialInstagramUrl;
  final String socialYoutubeUrl;
  final String supportPhone;
  final String partnershipPhone;
  final Map<HomeServiceCardKey, Map<String, dynamic>>? homeServiceCards;
  final num freeDeliveryFrom;
  final String firstOrderLabel;
  final String happyHourLabel;

  factory PublicSettings.fromJson(Map<String, dynamic> json) {
    return PublicSettings(
      appName: json['app_name'] as String? ?? 'Foodapp',
      homeTitle: json['home_title'] as String? ?? 'Foodapp',
      homeSubtitle: json['home_subtitle'] as String? ?? '',
      homeRestaurantsBannerImageUrl:
          json['home_restaurants_banner_image_url'] as String? ?? '',
      homeRestaurantsBannerTitle:
          json['home_restaurants_banner_title'] as String? ?? '',
      socialInstagramUrl: json['social_instagram_url'] as String? ?? '',
      socialYoutubeUrl: json['social_youtube_url'] as String? ?? '',
      supportPhone: json['support_phone'] as String? ?? '',
      partnershipPhone: json['partnership_phone'] as String? ?? '',
      homeServiceCards: parseHomeServiceCardsJson(json['home_service_cards']),
      freeDeliveryFrom: _offerNumber(json, 'free_delivery_from'),
      firstOrderLabel: _firstOrderLabel(json),
      happyHourLabel: _happyHourLabel(json),
    );
  }
}

num _offerNumber(Map<String, dynamic> json, String key) {
  final offers = json['offers'];
  if (offers is! Map) return 0;
  final value = offers[key];
  if (value is num) return value;
  return 0;
}

String _firstOrderLabel(Map<String, dynamic> json) {
  final offers = json['offers'];
  if (offers is! Map) return '';
  final first = offers['first_order'];
  if (first is! Map) return '';
  final type = first['type'];
  final value = first['value'];
  if (value is! num || value <= 0) return '';
  if (type == 'FIXED') return 'Birinchi buyurtmaga $value so‘m chegirma';
  return 'Birinchi buyurtmaga $value% chegirma';
}

String _happyHourLabel(Map<String, dynamic> json) {
  final offers = json['offers'];
  if (offers is! Map) return '';
  final hour = offers['happy_hour'];
  if (hour is! Map) return '';
  final percent = hour['percent'];
  if (percent is! num || percent <= 0) return '';
  return '${hour['start']}–${hour['end']} oralig‘ida $percent% chegirma';
}

final publicSettingsProvider =
    AsyncNotifierProvider<PublicSettingsNotifier, PublicSettings>(
  PublicSettingsNotifier.new,
);

class PublicSettingsNotifier extends AsyncNotifier<PublicSettings> {
  static const _key = 'public_settings';

  @override
  Future<PublicSettings> build() {
    final cache = JsonCache(ref.watch(sharedPreferencesProvider));
    final raw = cache.read(_key);
    PublicSettings? cached;
    if (raw is Map) {
      try {
        cached = PublicSettings.fromJson(Map<String, dynamic>.from(raw));
      } catch (_) {}
    }
    return showCachedThenRefresh(
      cached: cached,
      load: () async {
        final res = await ref.read(dioProvider).get<Map<String, dynamic>>('/settings/public');
        final json = res.data ?? <String, dynamic>{};
        await cache.write(_key, json);
        return PublicSettings.fromJson(json);
      },
      publish: (value) => state = AsyncData(value),
    );
  }
}
