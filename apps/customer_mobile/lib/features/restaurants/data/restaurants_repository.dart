import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/storage_providers.dart';
import '../../../shared/models/banner_model.dart';
import '../../../shared/models/paginated_response.dart';
import '../../../shared/models/restaurant_model.dart';

final restaurantsRepositoryProvider = Provider<RestaurantsRepository>((ref) {
  return RestaurantsRepository(
    ref.watch(dioProvider),
    JsonCache(ref.watch(sharedPreferencesProvider)),
  );
});

class RestaurantsRepository {
  RestaurantsRepository(this._dio, this._cache);

  final Dio _dio;
  final JsonCache _cache;

  List<BannerModel>? cachedBanners({String? citySlug}) {
    return _cache.readList('banners.${citySlug ?? ''}', BannerModel.fromJson);
  }

  Future<List<BannerModel>> fetchBanners({String? citySlug}) async {
    final res = await _dio.get<List<dynamic>>(
      ApiPaths.banners,
      queryParameters: {
        if (citySlug != null && citySlug.isNotEmpty) 'city': citySlug,
      },
    );
    await _cache.write('banners.${citySlug ?? ''}', res.data ?? []);
    return (res.data ?? [])
        .whereType<Map>()
        .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  String _restaurantsKey({String? search, String? citySlug}) {
    return 'restaurants.${citySlug ?? ''}.${search ?? ''}';
  }

  List<RestaurantModel>? cachedRestaurants({String? search, String? citySlug}) {
    final raw = _cache.read(_restaurantsKey(search: search, citySlug: citySlug));
    if (raw is! Map) return null;
    try {
      return PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw),
        RestaurantModel.fromJson,
      ).data;
    } catch (_) {
      return null;
    }
  }

  Future<List<RestaurantModel>> fetchUniqueShops({String? citySlug}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.businesses,
      queryParameters: {
        'limit': 50,
        'type': 'local',
        if (citySlug != null && citySlug.isNotEmpty) 'city': citySlug,
      },
    );
    return PaginatedResponse.fromJson(
      res.data!,
      RestaurantModel.fromJson,
    ).data;
  }

  Future<List<RestaurantModel>> fetchRestaurants({
    String? search,
    String? citySlug,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.businesses,
      queryParameters: {
        'limit': 50,
        'vertical': 'restaurant',
        if (search != null && search.isNotEmpty) 'search': search,
        if (citySlug != null && citySlug.isNotEmpty) 'city': citySlug,
      },
    );
    await _cache.write(_restaurantsKey(search: search, citySlug: citySlug), res.data);
    return PaginatedResponse.fromJson(
      res.data!,
      RestaurantModel.fromJson,
    ).data;
  }

  RestaurantModel? cachedRestaurant(String slugOrId) {
    final raw = _cache.read('restaurant.menu.$slugOrId');
    if (raw is! Map) return null;
    try {
      return RestaurantModel.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  Future<RestaurantModel> fetchRestaurantDetail(String slugOrId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.restaurantDetail(slugOrId),
    );
    final model = RestaurantModel.fromJson(res.data!);
    unawaited(_cache.write('restaurant.menu.$slugOrId', res.data));
    return model;
  }

  List<ProductModel>? cachedProducts(String restaurantId) {
    return _cache.readList('menu.v2.$restaurantId', ProductModel.fromJson);
  }

  Future<List<DishSearchHit>> fetchDishesByCategory(
    String slug, {
    String? citySlug,
  }) async {
    final hits = <DishSearchHit>[];
    var page = 1;
    while (page <= 8) {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiPaths.products,
        queryParameters: {
          'categorySlug': slug,
          'page': page,
          'limit': 100,
          if (citySlug != null && citySlug.isNotEmpty) 'city': citySlug,
        },
      );
      final parsed = PaginatedResponse.fromJson(
        res.data!,
        DishSearchHit.fromJson,
      );
      for (final hit in parsed.data) {
        if (hit.restaurantSlug.isNotEmpty) hits.add(hit);
      }
      final pages = parsed.totalPages ?? page;
      if (parsed.data.isEmpty || page >= pages) break;
      page += 1;
    }
    return hits;
  }

  Future<List<DishSearchHit>> searchDishes(String query, {String? citySlug}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.products,
      queryParameters: {
        'search': query,
        'limit': 20,
        if (citySlug != null && citySlug.isNotEmpty) 'city': citySlug,
      },
    );
    return PaginatedResponse.fromJson(
      res.data!,
      DishSearchHit.fromJson,
    ).data;
  }

  Future<List<ProductModel>> fetchProducts(String restaurantId) async {
    final res = await _dio.get<List<dynamic>>(
      ApiPaths.productsByRestaurant(restaurantId),
    );
    final list = (res.data ?? [])
        .whereType<Map>()
        .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    unawaited(_cache.write('menu.v2.$restaurantId', res.data ?? []));
    return list;
  }

  Future<List<ProductCategoryModel>> fetchCategories(String businessId) async {
    final res = await _dio.get<List<dynamic>>(
      ApiPaths.categoriesByBusiness(businessId),
    );
    return (res.data ?? [])
        .whereType<Map>()
        .map((e) => ProductCategoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
