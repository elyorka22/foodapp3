import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_parse.dart';
import '../../../shared/models/category_model.dart';

final categoriesRepositoryProvider = Provider<CategoriesRepository>((ref) {
  return CategoriesRepository(ref.watch(dioProvider));
});

class CategoriesRepository {
  CategoriesRepository(this._dio);

  final Dio _dio;

  /// Dish categories for restaurants, store categories when [businessId] is a shop.
  Future<List<CategoryModel>> fetchForBusiness(String businessId) async {
    final res = await _dio.get<dynamic>(
      ApiPaths.categories,
      queryParameters: {'businessId': businessId},
    );
    final list = parseListResponse(res.data).map(CategoryModel.fromJson).toList();
    list.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      if (byOrder != 0) return byOrder;
      return a.name.compareTo(b.name);
    });
    return list;
  }

  Future<void> createShopCategory({
    required String businessId,
    required String name,
    required String slug,
    int sortOrder = 0,
  }) async {
    await _dio.post<dynamic>(
      ApiPaths.categories,
      data: {
        'businessId': businessId,
        'name': name,
        'slug': slug,
        'sortOrder': sortOrder,
      },
    );
  }

  Future<void> updateShopCategory({
    required String id,
    String? name,
    int? sortOrder,
  }) async {
    await _dio.patch<dynamic>(
      '${ApiPaths.categories}/$id',
      data: {
        if (name != null) 'name': name,
        if (sortOrder != null) 'sortOrder': sortOrder,
      },
    );
  }

  Future<void> deleteShopCategory(String id) async {
    await _dio.delete<dynamic>('${ApiPaths.categories}/$id');
  }
}

String shopCategorySlug(String name) {
  final lower = name.trim().toLowerCase();
  final buf = StringBuffer();
  var dash = false;
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final ok = RegExp(r'[a-z0-9]').hasMatch(ch);
    if (ok) {
      buf.write(ch);
      dash = false;
    } else if (!dash && buf.isNotEmpty) {
      buf.write('-');
      dash = true;
    }
  }
  var slug = buf.toString().replaceAll(RegExp(r'-+$'), '');
  if (slug.length < 2) {
    slug = 'cat-${DateTime.now().millisecondsSinceEpoch}';
  }
  return slug;
}
