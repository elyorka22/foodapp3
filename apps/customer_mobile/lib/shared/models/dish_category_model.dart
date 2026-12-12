import '../../core/utils/json_parse.dart';
import '../../core/utils/image_url.dart';

class DishCategoryModel {
  const DishCategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.imageUrl,
    this.imageScale,
    this.imagePositionX,
    this.imagePositionY,
    this.sortOrder,
    this.productCount,
  });

  final String id;
  final String name;
  final String slug;
  final String? imageUrl;
  final int? imageScale;
  final int? imagePositionX;
  final int? imagePositionY;
  final int? sortOrder;
  final int? productCount;

  String? get resolvedImageUrl => resolveImageUrl(imageUrl);

  factory DishCategoryModel.fromJson(Map<String, dynamic> json) {
    final count = json['_count'];
    return DishCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      imageUrl: parseString(json['imageUrl']),
      imageScale: (json['imageScale'] as num?)?.toInt(),
      imagePositionX: (json['imagePositionX'] as num?)?.toInt(),
      imagePositionY: (json['imagePositionY'] as num?)?.toInt(),
      sortOrder: (json['sortOrder'] as num?)?.toInt(),
      productCount: count is Map ? (count['products'] as num?)?.toInt() : null,
    );
  }
}

class CategoryProductModel {
  const CategoryProductModel({
    required this.id,
    required this.name,
    required this.price,
    this.saleUnit,
    this.description,
    this.imageUrl,
    this.restaurantId,
    this.restaurantName,
    this.restaurantSlug,
  });

  final String id;
  final String name;
  final num price;
  final String? saleUnit;
  final String? description;
  final String? imageUrl;
  final String? restaurantId;
  final String? restaurantName;
  final String? restaurantSlug;

  factory CategoryProductModel.fromJson(Map<String, dynamic> json) {
    final images = json['images'];
    String? imageUrl;
    if (images is List && images.isNotEmpty) {
      final first = images.first;
      if (first is Map) imageUrl = parseString(first['url']);
    }
    final business = json['business'];
    return CategoryProductModel(
      id: json['id'] as String,
      name: json['name'] as String,
      price: parseNum(json['price']),
      saleUnit: parseString(json['saleUnit']) ?? 'dona',
      description: parseString(json['description']),
      imageUrl: imageUrl != null ? resolveImageUrl(imageUrl) : null,
      restaurantId: business is Map ? parseString(business['id']) : null,
      restaurantName: business is Map ? parseString(business['name']) : null,
      restaurantSlug: business is Map ? parseString(business['slug']) : null,
    );
  }
}
