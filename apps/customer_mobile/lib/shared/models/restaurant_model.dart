import '../../core/utils/json_parse.dart';

class RestaurantCategoryModel {
  const RestaurantCategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.imageUrl,
    this.imageScale,
    this.imagePositionX,
    this.imagePositionY,
    this.sortOrder,
  });

  final String id;
  final String name;
  final String slug;
  final String? imageUrl;
  final int? imageScale;
  final int? imagePositionX;
  final int? imagePositionY;
  final int? sortOrder;

  factory RestaurantCategoryModel.fromJson(Map<String, dynamic> json) {
    return RestaurantCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      imageUrl: parseString(json['imageUrl']),
      imageScale: parseIntOrNull(json['imageScale']),
      imagePositionX: parseIntOrNull(json['imagePositionX']),
      imagePositionY: parseIntOrNull(json['imagePositionY']),
      sortOrder: parseIntOrNull(json['sortOrder']),
    );
  }
}

class RestaurantModel {
  const RestaurantModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.logoUrl,
    this.coverUrl,
    this.coverPositionX,
    this.coverPositionY,
    this.coverScale,
    this.minOrderAmount,
    this.avgPrepMinutes,
    this.deliveryMinutes,
    this.averageRating,
    this.reviewCount,
    this.isOpen,
    this.closesAt,
    this.closingSoon,
    this.minutesUntilClose,
    this.catalogMode,
    this.kind,
    this.businessTypeSlug,
    this.phone,
    this.address,
    this.categories,
    this.products,
    this.allCategoriesImageUrl,
    this.allCategoriesImageScale,
    this.allCategoriesImagePositionX,
    this.allCategoriesImagePositionY,
  });

  final String id;
  final String name;
  final String slug;
  final String? description;
  final String? logoUrl;
  final String? coverUrl;
  final int? coverPositionX;
  final int? coverPositionY;
  final int? coverScale;
  final num? minOrderAmount;
  final int? avgPrepMinutes;
  final int? deliveryMinutes;
  final double? averageRating;
  final int? reviewCount;
  final bool? isOpen;
  final String? closesAt;
  final bool? closingSoon;
  final int? minutesUntilClose;
  final String? catalogMode;
  final String? kind;
  final String? businessTypeSlug;
  final String? phone;
  final String? address;
  final List<RestaurantCategoryModel>? categories;
  final List<ProductModel>? products;
  final String? allCategoriesImageUrl;
  final int? allCategoriesImageScale;
  final int? allCategoriesImagePositionX;
  final int? allCategoriesImagePositionY;

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    final cats = json['productCategories'] ?? json['categories'];
    final prods = json['products'];
    final bt = json['businessType'];
    final btMap = bt is Map ? Map<String, dynamic>.from(bt) : null;
    return RestaurantModel(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      description: json['description'] as String?,
      logoUrl: json['logoUrl'] as String?,
      coverUrl: json['coverUrl'] as String?,
      coverPositionX: parseIntOrNull(json['coverPositionX']),
      coverPositionY: parseIntOrNull(json['coverPositionY']),
      coverScale: parseIntOrNull(json['coverScale']),
      minOrderAmount: parseNumOrNull(json['minOrderAmount']),
      avgPrepMinutes: parseIntOrNull(json['avgPrepMinutes']),
      deliveryMinutes: parseIntOrNull(json['deliveryMinutes']) ??
          parseIntOrNull(json['avgPrepMinutes']),
      averageRating: parseDoubleOrNull(json['averageRating']),
      reviewCount: parseIntOrNull(json['reviewCount']),
      isOpen: json['isOpen'] as bool?,
      closesAt: json['closesAt'] as String?,
      closingSoon: json['closingSoon'] as bool?,
      minutesUntilClose: parseIntOrNull(json['minutesUntilClose']),
      catalogMode: json['catalogMode'] as String? ?? 'CATALOG',
      kind: json['kind'] as String?,
      businessTypeSlug: parseString(btMap?['slug']),
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      allCategoriesImageUrl: parseString(btMap?['allCategoriesImageUrl']),
      allCategoriesImageScale:
          parseIntOrNull(btMap?['allCategoriesImageScale']),
      allCategoriesImagePositionX:
          parseIntOrNull(btMap?['allCategoriesImagePositionX']),
      allCategoriesImagePositionY:
          parseIntOrNull(btMap?['allCategoriesImagePositionY']),
      categories: cats is List
          ? cats
              .whereType<Map>()
              .map((e) => RestaurantCategoryModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : null,
      products: prods is List
          ? prods
              .whereType<Map>()
              .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : null,
    );
  }
}

class ProductSizeModel {
  const ProductSizeModel({
    required this.id,
    required this.label,
    required this.price,
    this.comparePrice,
    this.detail,
  });

  final String id;
  final String label;
  final num price;
  final num? comparePrice;
  final String? detail;

  factory ProductSizeModel.fromJson(Map<String, dynamic> json) {
    return ProductSizeModel(
      id: parseString(json['id']) ?? '',
      label: parseString(json['label']) ?? '',
      price: parseNum(json['price']),
      comparePrice: json['comparePrice'] != null ? parseNum(json['comparePrice']) : null,
      detail: parseString(json['detail']),
    );
  }
}

class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.price,
    this.comparePrice,
    this.saleUnit,
    this.saleGrams,
    this.description,
    this.imageUrl,
    this.categoryId,
    this.isAvailable,
    this.sizes = const [],
  });

  final String id;
  final String name;
  final num price;
  final num? comparePrice;
  final String? saleUnit;
  final int? saleGrams;
  final String? description;
  final String? imageUrl;
  final String? categoryId;
  final bool? isAvailable;
  final List<ProductSizeModel> sizes;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final images = json['images'];
    String? imageUrl = parseString(json['imageUrl']);
    if (imageUrl == null && images is List && images.isNotEmpty) {
      final first = images.first;
      if (first is Map) {
        imageUrl = parseString(first['url']);
      }
    }
    return ProductModel(
      id: json['id'] as String,
      name: json['name'] as String,
      price: parseNum(json['price']),
      comparePrice: json['comparePrice'] != null ? parseNum(json['comparePrice']) : null,
      saleUnit: parseString(json['saleUnit']) ?? 'dona',
      saleGrams: parseIntOrNull(json['saleGrams']),
      description: parseString(json['description']),
      imageUrl: imageUrl,
      categoryId: parseString(json['dishCategoryId'] ?? json['productCategoryId'] ?? json['categoryId']),
      isAvailable: parseBool(json['isAvailable']),
      sizes: json['sizes'] is List
          ? (json['sizes'] as List)
              .whereType<Map>()
              .map((e) => ProductSizeModel.fromJson(Map<String, dynamic>.from(e)))
              .where((s) => s.id.isNotEmpty && s.label.isNotEmpty)
              .toList()
          : const [],
    );
  }

  /// Keeps the menu card, but copies a size list from the full product row.
  ProductModel withChoiceFrom(ProductModel? full) {
    if (full == null) return this;
    final nextSizes = full.sizes.length > sizes.length ? full.sizes : sizes;
    final note = description?.trim();
    final fullNote = full.description?.trim();
    final nextNote = note != null && note.isNotEmpty
        ? description
        : (fullNote != null && fullNote.isNotEmpty ? full.description : description);
    return ProductModel(
      id: id,
      name: name,
      price: price,
      comparePrice: comparePrice,
      saleUnit: saleUnit,
      saleGrams: saleGrams ?? full.saleGrams,
      description: nextNote,
      imageUrl: imageUrl ?? full.imageUrl,
      categoryId: categoryId ?? full.categoryId,
      isAvailable: isAvailable,
      sizes: nextSizes,
    );
  }
}

List<ProductModel> menuProductsWithChoices(
  List<ProductModel> menu,
  List<ProductModel>? full,
) {
  if (menu.isEmpty) return full ?? const [];
  if (full == null || full.isEmpty) return menu;
  final byId = <String, ProductModel>{};
  for (final product in full) {
    byId[product.id] = product;
  }
  return [
    for (final product in menu) product.withChoiceFrom(byId[product.id]),
  ];
}

/// A dish from the ready-meals search, with the restaurant it belongs to.
class DishSearchHit {
  const DishSearchHit({
    required this.product,
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantSlug,
  });

  final ProductModel product;
  final String restaurantId;
  final String restaurantName;
  final String restaurantSlug;

  factory DishSearchHit.fromJson(Map<String, dynamic> json) {
    final business = json['business'];
    final map = business is Map ? Map<String, dynamic>.from(business) : <String, dynamic>{};
    return DishSearchHit(
      product: ProductModel.fromJson(json),
      restaurantId: parseString(map['id']) ?? '',
      restaurantName: parseString(map['name']) ?? '',
      restaurantSlug: parseString(map['slug']) ?? '',
    );
  }
}

class ProductCategoryModel {
  const ProductCategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.imageUrl,
    this.imageScale,
    this.imagePositionX,
    this.imagePositionY,
    this.sortOrder,
  });

  final String id;
  final String name;
  final String slug;
  final String? imageUrl;
  final int? imageScale;
  final int? imagePositionX;
  final int? imagePositionY;
  final int? sortOrder;

  factory ProductCategoryModel.fromJson(Map<String, dynamic> json) {
    return ProductCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      imageUrl: parseString(json['imageUrl']),
      imageScale: parseIntOrNull(json['imageScale']),
      imagePositionX: parseIntOrNull(json['imagePositionX']),
      imagePositionY: parseIntOrNull(json['imagePositionY']),
      sortOrder: parseIntOrNull(json['sortOrder']),
    );
  }
}
