import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/json_cache.dart';
import '../../../core/storage/storage_providers.dart';
import '../../../shared/models/dish_category_model.dart';
import '../../../shared/models/paginated_response.dart';

final dishCategoriesRepositoryProvider = Provider<DishCategoriesRepository>((ref) {
  return DishCategoriesRepository(
    ref.watch(dioProvider),
    JsonCache(ref.watch(sharedPreferencesProvider)),
  );
});

class DishCategoriesRepository {
  DishCategoriesRepository(this._dio, this._cache);

  final Dio _dio;
  final JsonCache _cache;

  List<DishCategoryModel>? cachedCategories() {
    return _cache.readList('dish_categories', DishCategoryModel.fromJson);
  }

  Future<List<DishCategoryModel>> fetchCategories() async {
    final res = await _dio.get<List<dynamic>>(ApiPaths.dishCategories);
    await _cache.write('dish_categories', res.data ?? []);
    return (res.data ?? [])
        .whereType<Map>()
        .map((e) => DishCategoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<CategoryProductModel>> fetchProductsByCategory(String slug, {int page = 1}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.products,
      queryParameters: {
        'categorySlug': slug,
        'page': page,
        'limit': 24,
      },
    );
    return PaginatedResponse.fromJson(
      res.data!,
      CategoryProductModel.fromJson,
    ).data;
  }
}
