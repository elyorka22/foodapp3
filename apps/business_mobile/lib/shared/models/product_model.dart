import '../../core/utils/json_parse.dart';

class ProductSizeModel {
  const ProductSizeModel({
    required this.label,
    required this.price,
    this.comparePrice,
    this.detail,
  });

  final String label;
  final num price;
  final num? comparePrice;
  final String? detail;

  Map<String, dynamic> toJson() => {
        'label': label,
        'price': price,
        'comparePrice': comparePrice,
        if (detail != null && detail!.isNotEmpty) 'detail': detail,
      };
}

class ProductModel {
  const ProductModel({
    this.id,
    required this.name,
    required this.price,
    this.isAvailable = true,
    this.description,
    this.businessId,
    this.dishCategoryId,
    this.productCategoryId,
    this.imageUrl,
    this.slug,
    this.comparePrice,
    this.sizes = const [],
    this.saleUnit = 'dona',
    this.saleGrams,
  });

  final String? id;
  final String name;
  final num price;
  final bool isAvailable;
  final String? description;
  final String? businessId;
  final String? dishCategoryId;
  final String? productCategoryId;
  final String? imageUrl;
  final String? slug;
  final num? comparePrice;
  final List<ProductSizeModel> sizes;
  final String saleUnit;
  final int? saleGrams;

  String? get categoryId => dishCategoryId ?? productCategoryId;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final images = json['images'];
    String? imageUrl;
    if (images is List && images.isNotEmpty) {
      Map? picked;
      for (final item in images) {
        if (item is Map && item['isPrimary'] == true) {
          picked = item;
          break;
        }
      }
      picked ??= images.last is Map ? images.last as Map : null;
      imageUrl = picked?['url'] as String?;
    }
    final category = json['category'];
    String? dishCategoryId = json['dishCategoryId'] as String?;
    String? productCategoryId = json['productCategoryId'] as String?;
    if (category is Map) {
      final categoryId = category['id'] as String?;
      if (dishCategoryId == null && productCategoryId == null) {
        dishCategoryId = categoryId;
      }
    }

    return ProductModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      price: parseNum(json['price']),
      isAvailable: json['isAvailable'] as bool? ?? true,
      description: json['description'] as String?,
      businessId: json['businessId'] as String? ?? json['restaurantId'] as String?,
      dishCategoryId: dishCategoryId,
      productCategoryId: productCategoryId,
      imageUrl: imageUrl,
      slug: json['slug'] as String?,
      comparePrice: json['comparePrice'] != null ? parseNum(json['comparePrice']) : null,
      sizes: _readSizes(json['sizes']),
      saleUnit: (json['saleUnit'] as String?)?.trim().isNotEmpty == true
          ? json['saleUnit'] as String
          : 'dona',
      saleGrams: json['saleGrams'] is num ? (json['saleGrams'] as num).toInt() : null,
    );
  }

  static List<ProductSizeModel> _readSizes(Object? raw) {
    if (raw is! List) return const [];
    final sizes = <ProductSizeModel>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final label = item['label'] as String? ?? '';
      if (label.trim().isEmpty) continue;
      final detail = item['detail'] as String?;
      sizes.add(ProductSizeModel(
        label: label,
        price: parseNum(item['price']),
        comparePrice: item['comparePrice'] != null ? parseNum(item['comparePrice']) : null,
        detail: detail != null && detail.trim().isNotEmpty ? detail.trim() : null,
      ));
    }
    return sizes;
  }

  Map<String, dynamic> toCreateJson(String businessId, {required bool isStore}) {
    final categoryId = dishCategoryId ?? productCategoryId;
    return {
      'businessId': businessId,
      'name': name,
      'price': price,
      'comparePrice': comparePrice,
      if (description != null && description!.isNotEmpty) 'description': description,
      'isAvailable': isAvailable,
      if (isStore && categoryId != null) 'productCategoryId': categoryId,
      if (!isStore && categoryId != null) 'dishCategoryId': categoryId,
      if (!isStore) 'sizes': [for (final size in sizes) size.toJson()],
      if (isStore) 'saleUnit': saleUnit,
      if (isStore) 'saleGrams': saleUnit == 'gr' ? saleGrams : null,
    };
  }

  Map<String, dynamic> toUpdateJson({required bool isStore}) {
    final categoryId = dishCategoryId ?? productCategoryId;
    final keptSlug = slug?.trim();
    return {
      'name': name,
      if (keptSlug != null && keptSlug.isNotEmpty) 'slug': keptSlug,
      'price': price,
      'comparePrice': comparePrice,
      if (description != null) 'description': description,
      'isAvailable': isAvailable,
      if (isStore && categoryId != null) 'productCategoryId': categoryId,
      if (!isStore && categoryId != null) 'dishCategoryId': categoryId,
      if (!isStore) 'sizes': [for (final size in sizes) size.toJson()],
      if (isStore) 'saleUnit': saleUnit,
      if (isStore) 'saleGrams': saleUnit == 'gr' ? saleGrams : null,
    };
  }
}
