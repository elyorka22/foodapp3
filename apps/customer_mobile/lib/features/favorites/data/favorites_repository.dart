import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_parse.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return FavoritesRepository(ref.watch(dioProvider));
});

class FavoriteItem {
  const FavoriteItem({
    required this.productId,
    required this.businessId,
    required this.name,
    required this.price,
    required this.businessName,
    required this.businessSlug,
    required this.businessKind,
    this.comparePrice,
    this.saleUnit,
    this.imageUrl,
  });

  final String productId;
  final String businessId;
  final String name;
  final num price;
  final num? comparePrice;
  final String? saleUnit;
  final String? imageUrl;
  final String businessName;
  final String businessSlug;
  final String businessKind;

  bool get isPlace => productId.isEmpty;

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    final product = json['product'] is Map
        ? Map<String, dynamic>.from(json['product'] as Map)
        : <String, dynamic>{};
    final business = json['business'] is Map
        ? Map<String, dynamic>.from(json['business'] as Map)
        : <String, dynamic>{};
    return FavoriteItem(
      productId: parseString(json['productId']) ?? '',
      businessId: parseString(json['businessId']) ?? '',
      name: parseString(product['name']) ?? parseString(business['name']) ?? '',
      price: parseNum(product['price']),
      comparePrice: product['comparePrice'] != null
          ? parseNum(product['comparePrice'])
          : null,
      saleUnit: parseString(product['saleUnit']),
      imageUrl: parseString(product['imageUrl']),
      businessName: parseString(business['name']) ?? '',
      businessSlug: parseString(business['slug']) ?? '',
      businessKind: parseString(business['kind']) ?? 'STORE',
    );
  }
}

class FavoritesRepository {
  FavoritesRepository(this._dio);

  final Dio _dio;

  Future<List<FavoriteItem>> list() async {
    final res = await _dio.get<Map<String, dynamic>>(ApiPaths.customerFavorites);
    final raw = res.data?['items'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((item) => FavoriteItem.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.productId.isNotEmpty)
        .toList();
  }

  Future<void> add({
    required String productId,
    required String businessId,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      ApiPaths.customerFavorites,
      data: {'productId': productId, 'businessId': businessId},
    );
  }

  Future<void> remove(String productId) async {
    await _dio.delete<Map<String, dynamic>>(
      '${ApiPaths.customerFavorites}/$productId',
    );
  }

  Future<void> addPlace(String businessId) async {
    await _dio.post<Map<String, dynamic>>(
      ApiPaths.customerFavorites,
      data: {'businessId': businessId},
    );
  }

  Future<void> removePlace(String businessId) async {
    await _dio.delete<Map<String, dynamic>>(
      '${ApiPaths.customerFavorites}/place/$businessId',
    );
  }
}
