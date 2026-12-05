import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_parse.dart';
import 'banner_model.dart';
import 'promo_model.dart';

class PromotionsRepository {
  PromotionsRepository(this._dio);

  final Dio _dio;

  Future<List<ControlPromoCode>> fetchPromoCodes() async {
    final res = await _dio.get<dynamic>(ApiPaths.promoCodes);
    return parseObjectList(res.data).map(ControlPromoCode.fromJson).toList();
  }

  Future<ControlPromoCode> createPromoCode({
    required String code,
    required String type,
    required num value,
    num? minimumOrderAmount,
    num? maximumDiscount,
    int? usageLimit,
    bool oncePerCustomer = true,
    String? startsAt,
    String? expiresAt,
    bool isActive = true,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      ApiPaths.promoCodes,
      data: {
        'code': code,
        'type': type,
        'value': value,
        'isActive': isActive,
        'oncePerCustomer': oncePerCustomer,
        if (minimumOrderAmount != null) 'minimumOrderAmount': minimumOrderAmount,
        if (maximumDiscount != null) 'maximumDiscount': maximumDiscount,
        if (usageLimit != null) 'usageLimit': usageLimit,
        if (startsAt != null && startsAt.isNotEmpty) 'startsAt': startsAt,
        if (expiresAt != null && expiresAt.isNotEmpty) 'expiresAt': expiresAt,
      },
    );
    return ControlPromoCode.fromJson(res.data ?? <String, dynamic>{});
  }

  Future<ControlPromoCode> updatePromoCode(
    String id, {
    String? code,
    String? type,
    num? value,
    bool? isActive,
    num? minimumOrderAmount,
    num? maximumDiscount,
    int? usageLimit,
    bool clearUsageLimit = false,
    bool? oncePerCustomer,
    String? startsAt,
    String? expiresAt,
    bool clearStartsAt = false,
    bool clearExpiresAt = false,
  }) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.promoCode(id),
      data: {
        if (code != null) 'code': code,
        if (type != null) 'type': type,
        if (value != null) 'value': value,
        if (isActive != null) 'isActive': isActive,
        if (minimumOrderAmount != null) 'minimumOrderAmount': minimumOrderAmount,
        if (maximumDiscount != null) 'maximumDiscount': maximumDiscount,
        if (usageLimit != null) 'usageLimit': usageLimit,
        if (clearUsageLimit) 'usageLimit': null,
        if (oncePerCustomer != null) 'oncePerCustomer': oncePerCustomer,
        if (startsAt != null && startsAt.isNotEmpty) 'startsAt': startsAt,
        if (clearStartsAt) 'startsAt': null,
        if (expiresAt != null && expiresAt.isNotEmpty) 'expiresAt': expiresAt,
        if (clearExpiresAt) 'expiresAt': null,
      },
    );
    return ControlPromoCode.fromJson(res.data ?? <String, dynamic>{});
  }

  Future<void> deletePromoCode(String id) async {
    await _dio.delete<dynamic>(ApiPaths.promoCode(id));
  }

  Future<List<ControlBanner>> fetchBannersAdmin() async {
    final res = await _dio.get<dynamic>(ApiPaths.bannersAdmin);
    return parseObjectList(res.data).map(ControlBanner.fromJson).toList();
  }

  Future<ControlBanner> createBanner({
    required String imageUrl,
    required String cityId,
    String? title,
    String? link,
    String? linkBusinessId,
    String? placement,
    int? sortOrder,
    bool isActive = true,
    String? description,
    String? restaurantId,
    int? imageScale,
    int? imagePositionX,
    int? imagePositionY,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      ApiPaths.banners,
      data: {
        'imageUrl': imageUrl,
        'isActive': isActive,
        'cityId': cityId,
        if (title != null) 'title': title,
        if (link != null) 'link': link,
        if (linkBusinessId != null && linkBusinessId.isNotEmpty)
          'linkBusinessId': linkBusinessId,
        if (placement != null) 'placement': placement,
        if (sortOrder != null) 'sortOrder': sortOrder,
        if (description != null) 'description': description,
        if (restaurantId != null && restaurantId.isNotEmpty)
          'restaurantId': restaurantId,
        if (imageScale != null) 'imageScale': imageScale,
        if (imagePositionX != null) 'imagePositionX': imagePositionX,
        if (imagePositionY != null) 'imagePositionY': imagePositionY,
      },
    );
    return ControlBanner.fromJson(res.data ?? <String, dynamic>{});
  }

  Future<ControlBanner> updateBanner(
    String id, {
    String? title,
    String? imageUrl,
    String? cityId,
    String? link,
    String? linkBusinessId,
    String? placement,
    bool? isActive,
    int? sortOrder,
    String? description,
    String? restaurantId,
    int? imageScale,
    int? imagePositionX,
    int? imagePositionY,
  }) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.banner(id),
      data: {
        if (title != null) 'title': title,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (cityId != null) 'cityId': cityId,
        if (link != null) 'link': link,
        if (linkBusinessId != null && linkBusinessId.isNotEmpty)
          'linkBusinessId': linkBusinessId,
        if (placement != null) 'placement': placement,
        if (isActive != null) 'isActive': isActive,
        if (sortOrder != null) 'sortOrder': sortOrder,
        if (description != null) 'description': description,
        if (restaurantId != null) 'restaurantId': restaurantId,
        if (imageScale != null) 'imageScale': imageScale,
        if (imagePositionX != null) 'imagePositionX': imagePositionX,
        if (imagePositionY != null) 'imagePositionY': imagePositionY,
      },
    );
    return ControlBanner.fromJson(res.data ?? <String, dynamic>{});
  }

  Future<void> deleteBanner(String id) async {
    await _dio.delete<dynamic>(ApiPaths.banner(id));
  }

  Future<void> reorderBanners(List<String> ids) async {
    await _dio.put<dynamic>(
      ApiPaths.bannersReorder,
      data: {'ids': ids},
    );
  }
}

final promotionsRepositoryProvider = Provider<PromotionsRepository>((ref) {
  return PromotionsRepository(ref.watch(dioProvider));
});
