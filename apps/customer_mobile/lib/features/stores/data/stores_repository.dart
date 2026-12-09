import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/storage_providers.dart';
import '../../../core/utils/business_kind.dart';
import '../../../shared/models/business_model.dart';
import '../../../shared/models/paginated_response.dart';
import '../../../shared/models/restaurant_model.dart';

final storesRepositoryProvider = Provider<StoresRepository>((ref) {
  return StoresRepository(
    ref.watch(dioProvider),
    JsonCache(ref.watch(sharedPreferencesProvider)),
  );
});

class StoresRepository {
  StoresRepository(this._dio, this._cache);

  final Dio _dio;
  final JsonCache _cache;

  List<BusinessTypeModel>? cachedBusinessTypes() {
    return _cache.readList('business_types', BusinessTypeModel.fromJson);
  }

  Future<List<BusinessTypeModel>> fetchBusinessTypes() async {
    final res = await _dio.get<List<dynamic>>(ApiPaths.businessTypes);
    await _cache.write('business_types', res.data ?? []);
    return (res.data ?? [])
        .whereType<Map>()
        .map((e) => BusinessTypeModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  String _storesKey({String? search, String? typeSlug, String? citySlug}) {
    return 'stores.${citySlug ?? ''}.${typeSlug ?? ''}.${search ?? ''}';
  }

  List<BusinessModel>? cachedStores({
    String? search,
    String? typeSlug,
    String? citySlug,
  }) {
    final raw = _cache.read(_storesKey(
      search: search,
      typeSlug: typeSlug,
      citySlug: citySlug,
    ));
    if (raw is! Map) return null;
    try {
      return PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw),
        BusinessModel.fromJson,
      ).data;
    } catch (_) {
      return null;
    }
  }

  Future<List<BusinessModel>> fetchStores({
    String? search,
    String? typeSlug,
    String? citySlug,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.businesses,
      queryParameters: {
        'limit': 50,
        'vertical': 'store',
        if (search != null && search.isNotEmpty) 'search': search,
        if (typeSlug != null) 'type': typeSlug,
        if (citySlug != null && citySlug.isNotEmpty) 'city': citySlug,
      },
    );
    await _cache.write(
      _storesKey(search: search, typeSlug: typeSlug, citySlug: citySlug),
      res.data,
    );
    final list = PaginatedResponse.fromJson(
      res.data!,
      BusinessModel.fromJson,
    ).data;
    return filterStoreBusinesses(
      list,
      kindOf: (b) => b.kind,
      typeSlugOf: (b) => b.businessType?.slug,
    );
  }

  Future<BusinessModel> fetchStoreDetail(String idOrSlug) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.businessDetail(idOrSlug),
    );
    return BusinessModel.fromJson(res.data!);
  }

  Future<List<ProductModel>> fetchProducts(String businessId) async {
    final res = await _dio.get<List<dynamic>>(
      ApiPaths.productsByRestaurant(businessId),
    );
    return (res.data ?? [])
        .whereType<Map>()
        .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Shared store categories for a marketplace type slug.
  List<ProductCategoryModel>? cachedTypeCategories(String typeSlug) {
    return _cache.readList(
      'type_categories.$typeSlug',
      ProductCategoryModel.fromJson,
    );
  }

  Future<List<ProductCategoryModel>> fetchTypeCategories(String typeSlug) async {
    final res = await _dio.get<List<dynamic>>(
      ApiPaths.categories,
      queryParameters: {'type': typeSlug},
    );
    await _cache.write('type_categories.$typeSlug', res.data ?? []);
    return (res.data ?? [])
        .whereType<Map>()
        .map(
          (e) => ProductCategoryModel.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }
}
