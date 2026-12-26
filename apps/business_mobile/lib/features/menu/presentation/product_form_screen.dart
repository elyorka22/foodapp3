import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/utils/safe_area_padding.dart';
import '../../../shared/models/category_model.dart';
import '../../../shared/models/product_model.dart';
import '../../../shared/widgets/food_app_button.dart';
import '../data/categories_repository.dart';
import '../data/products_repository.dart';
import '../data/upload_repository.dart';

class ProductFormArgs {
  const ProductFormArgs({
    required this.businessId,
    this.existing,
    this.isStore = false,
    this.isLocalShop = false,
  });

  final String businessId;
  final ProductModel? existing;
  final bool isStore;
  final bool isLocalShop;
}

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, required this.args});

  final ProductFormArgs args;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _promo = TextEditingController();
  final _picker = ImagePicker();
  final List<_SizeDraft> _sizes = [];

  bool _loading = false;
  bool _initialized = false;
  bool _isStore = false;
  bool _isLocalShop = false;
  bool _isAvailable = true;
  String _saleUnit = 'dona';
  int? _saleGrams;
  bool _useSizes = false;
  bool _promoOn = false;
  String? _error;
  String? _categoryId;
  String? _imageUrl;
  String? _localImagePath;
  String? _createdId;
  String? _createdSlug;
  List<CategoryModel> _categories = [];
  late final AppLifecycleListener _lifecycle;

  bool get _isEdit => widget.args.existing != null;

  /// Home while the number keyboard is open leaves a white bar on the price field.
  void _closeKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _promo.dispose();
    for (final row in _sizes) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final existing = widget.args.existing;
    _isStore = widget.args.isStore;
    _isLocalShop = widget.args.isLocalShop;
    try {
      _categories = await ref
          .read(categoriesRepositoryProvider)
          .fetchForBusiness(widget.args.businessId);
      _error = null;
    } catch (e) {
      _categories = [];
      _error = ApiException.formatError(e);
    }

    for (final row in _sizes) {
      row.dispose();
    }
    _sizes.clear();
    _useSizes = false;
    _promoOn = false;
    _promo.clear();

    if (existing != null) {
      _name.text = existing.name;
      _description.text = existing.description ?? '';
      _isAvailable = existing.isAvailable;
      _categoryId = existing.categoryId;
      final hasCategory = _categories.any((c) => c.id == _categoryId);
      if (!hasCategory) _categoryId = null;
      _imageUrl = existing.imageUrl;
      _saleUnit = existing.saleUnit;
      _saleGrams = existing.saleGrams;
      final oldPrice = existing.comparePrice;
      if (existing.sizes.length >= 2) {
        _useSizes = true;
        _price.text = existing.price.toString();
        for (final size in existing.sizes) {
          final sizeOld = size.comparePrice;
          final onSale = sizeOld != null && sizeOld > size.price;
          if (onSale) _promoOn = true;
          _sizes.add(_SizeDraft(
            label: size.label,
            price: onSale ? sizeOld.toString() : size.price.toString(),
            promo: onSale ? size.price.toString() : '',
            detail: size.detail ?? '',
          ));
        }
      } else if (oldPrice != null && oldPrice > existing.price) {
        _promoOn = true;
        _price.text = oldPrice.toString();
        _promo.text = existing.price.toString();
      } else {
        _price.text = existing.price.toString();
      }
    }

    if (mounted) setState(() => _initialized = true);
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _closeKeyboard,
      onResume: _closeKeyboard,
    );
    Future.microtask(_load);
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null) return;
    setState(() {
      _localImagePath = file.path;
      _imageUrl = null;
    });
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final sizeModels = <ProductSizeModel>[];
    final num price;
    num? comparePrice;
    if (!_isStore && _useSizes) {
      var anyPromo = false;
      for (final row in _sizes) {
        final label = row.label.text.trim();
        final basePrice = num.tryParse(row.price.text.trim());
        if (label.isEmpty || basePrice == null) {
          _showError(AppStrings.sizeRowInvalid);
          return;
        }
        final detail = row.detail.text.trim();
        num selling = basePrice;
        num? old;
        if (_promoOn && row.promo.text.trim().isNotEmpty) {
          final promo = num.tryParse(row.promo.text.trim());
          if (promo == null || promo >= basePrice) {
            _showError(AppStrings.promoPriceInvalid);
            return;
          }
          selling = promo;
          old = basePrice;
          anyPromo = true;
        }
        sizeModels.add(ProductSizeModel(
          label: label,
          price: selling,
          comparePrice: old,
          detail: detail.isEmpty ? null : detail,
        ));
      }
      if (sizeModels.length < 2) {
        _showError(AppStrings.sizesNeedTwo);
        return;
      }
      if (_promoOn && !anyPromo) {
        _showError(AppStrings.promoPriceInvalid);
        return;
      }
      var cheapest = sizeModels.first;
      for (final size in sizeModels) {
        if (size.price < cheapest.price) cheapest = size;
      }
      price = cheapest.price;
      comparePrice = cheapest.comparePrice;
    } else {
      final basePrice = num.tryParse(_price.text.trim());
      if (basePrice == null) return;
      final discountText = _promo.text.trim();
      if (discountText.isNotEmpty) {
        final discount = num.tryParse(discountText);
        if (discount == null || discount >= basePrice) {
          _showError(AppStrings.discountPriceInvalid);
          return;
        }
        price = discount;
        comparePrice = basePrice;
      } else {
        price = basePrice;
      }
    }
    if (_categoryId == null || _categoryId!.isEmpty) {
      _showError(_isStore ? AppStrings.selectStoreCategory : AppStrings.selectDishCategory);
      return;
    }
    if (_isLocalShop && _saleUnit == 'gr' && _saleGrams == null) {
      _showError(AppStrings.saleGramsRequired);
      return;
    }

    setState(() => _loading = true);
    try {
      final repo = ref.read(productsRepositoryProvider);
      final existingId = widget.args.existing?.id ?? _createdId;
      final product = ProductModel(
        id: existingId,
        name: name,
        price: price,
        comparePrice: comparePrice,
        description: _description.text.trim(),
        sizes: sizeModels,
        isAvailable: _isAvailable,
        dishCategoryId: _isStore ? null : _categoryId,
        productCategoryId: _isStore ? _categoryId : null,
        slug: widget.args.existing?.slug ?? _createdSlug,
        saleUnit: _isLocalShop ? _saleUnit : 'dona',
        saleGrams: _isLocalShop && _saleUnit == 'gr' ? _saleGrams : null,
      );

      ProductModel saved;
      if (existingId != null) {
        saved = await repo.updateProduct(product, isStore: _isStore);
      } else {
        saved = await repo.createProduct(
          product,
          widget.args.businessId,
          isStore: _isStore,
        );
        _createdId = saved.id;
        _createdSlug = saved.slug;
      }

      final imagePath = _localImagePath;
      if (imagePath != null && saved.id != null) {
        final url = await ref.read(uploadRepositoryProvider).uploadImage(imagePath);
        await repo.addProductImage(saved.id!, url);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.saved)),
      );
      context.pop(true);
    } catch (e) {
      if (mounted) _showError(ApiException.formatError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete() async {
    final existing = widget.args.existing;
    final id = existing?.id;
    if (id == null || _loading) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.delete),
        content: Text('${existing!.name} o\'chirilsinmi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _loading = true);
    try {
      await ref.read(productsRepositoryProvider).deleteProduct(id);
      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (mounted) _showError(ApiException.formatError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? AppStrings.editProduct : AppStrings.addProduct;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: !_initialized
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: AppSpacing.lg),
                      FoodAppButton(
                        label: AppStrings.retry,
                        onPressed: () {
                          setState(() => _initialized = false);
                          _load();
                        },
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: scrollSafePadding(
                  context,
                  base: const EdgeInsets.all(AppSpacing.xxl),
                ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _isStore ? AppStrings.storeCategory : AppStrings.dishCategory,
                    style: AppTypography.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_categories.isEmpty)
                    Text(
                      _isStore
                          ? AppStrings.noStoreCategoriesHint
                          : AppStrings.noDishCategoriesHint,
                      style: AppTypography.caption.copyWith(color: AppColors.danger),
                    )
                  else
                    DropdownButtonFormField<String>(
                      key: ValueKey(_categoryId ?? 'none'),
                      value: _categoryId,
                      decoration: InputDecoration(
                        labelText: _isStore
                            ? AppStrings.selectStoreCategory
                            : AppStrings.selectDishCategory,
                      ),
                      items: _categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: AppStrings.productName),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _description,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: AppStrings.productDescription,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                    if (_isStore || !_useSizes)
                    TextField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: !_isStore && _promoOn
                            ? AppStrings.oldPrice
                            : AppStrings.productPrice,
                      ),
                    ),
                  if (_isLocalShop) ...[
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      key: ValueKey(_saleUnit),
                      value: _saleUnit,
                      decoration: const InputDecoration(
                        labelText: AppStrings.saleUnitLabel,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'dona', child: Text(AppStrings.saleUnitDona)),
                        DropdownMenuItem(value: 'karobka', child: Text(AppStrings.saleUnitKarobka)),
                        DropdownMenuItem(value: 'kg', child: Text(AppStrings.saleUnitKg)),
                        DropdownMenuItem(value: 'gr', child: Text(AppStrings.saleUnitGram)),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _saleUnit = value;
                          if (_saleUnit != 'gr') _saleGrams = null;
                          if (_saleUnit == 'gr' && _saleGrams == null) _saleGrams = 100;
                        });
                      },
                    ),
                    if (_saleUnit == 'gr') ...[
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<int>(
                        key: ValueKey(_saleGrams ?? 0),
                        value: _saleGrams,
                        decoration: const InputDecoration(
                          labelText: AppStrings.saleGramsLabel,
                        ),
                        items: const [
                          DropdownMenuItem(value: 100, child: Text('100 g')),
                          DropdownMenuItem(value: 200, child: Text('200 g')),
                          DropdownMenuItem(value: 300, child: Text('300 g')),
                          DropdownMenuItem(value: 500, child: Text('500 g')),
                        ],
                        onChanged: (value) => setState(() => _saleGrams = value),
                      ),
                    ],
                  ],
                  if (_isEdit && (_isStore || !_useSizes)) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _promo,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: AppStrings.discountPrice),
                    ),
                  ],
                  if (!_isStore) ...[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(AppStrings.sizesToggle),
                      value: _useSizes,
                      onChanged: (value) {
                        setState(() {
                          _useSizes = value;
                          if (value && _sizes.length < 2) {
                            while (_sizes.length < 2) {
                              _sizes.add(_SizeDraft());
                            }
                          }
                        });
                      },
                    ),
                    if (_useSizes) ...[
                      for (var i = 0; i < _sizes.length; i++) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _sizes[i].label,
                                decoration: const InputDecoration(labelText: AppStrings.sizeLabel),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TextField(
                                controller: _sizes[i].price,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(
                                  labelText: _promoOn ? AppStrings.oldPrice : AppStrings.productPrice,
                                ),
                              ),
                            ),
                            if (_sizes.length > 2)
                              IconButton(
                                onPressed: () {
                                  final row = _sizes.removeAt(i);
                                  row.dispose();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                              ),
                          ],
                        ),
                        TextField(
                          controller: _sizes[i].detail,
                          decoration: const InputDecoration(labelText: AppStrings.sizeDetail),
                        ),
                        if (_promoOn)
                          TextField(
                            controller: _sizes[i].promo,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: AppStrings.promoPrice),
                          ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => setState(() => _sizes.add(_SizeDraft())),
                          child: const Text(AppStrings.addSize),
                        ),
                      ),
                    ],
                  ],
                  if (_isEdit && !_isStore && _useSizes) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            if (_promoOn) {
                              _promoOn = false;
                              _promo.clear();
                              for (final row in _sizes) {
                                row.promo.clear();
                              }
                            } else {
                              _promoOn = true;
                            }
                          });
                        },
                        child: Text(_promoOn ? AppStrings.removePromo : AppStrings.applyPromo),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text(AppStrings.productImage, style: AppTypography.subtitle),
                  const SizedBox(height: AppSpacing.sm),
                  _ImagePickerTile(
                    imageUrl: _imageUrl,
                    localPath: _localImagePath,
                    onPick: _pickImage,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(AppStrings.available),
                    value: _isAvailable,
                    onChanged: (v) => setState(() => _isAvailable = v),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  FoodAppButton(
                    label: AppStrings.save,
                    isLoading: _loading,
                    onPressed: _save,
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: _loading ? null : _delete,
                      child: Text(
                        AppStrings.delete,
                        style: AppTypography.subtitle.copyWith(color: AppColors.danger),
                      ),
                    ),
                  ],
                ],
              ),
            ),
      ),
    );
  }
}

class _ImagePickerTile extends StatelessWidget {
  const _ImagePickerTile({
    required this.imageUrl,
    required this.localPath,
    required this.onPick,
  });

  final String? imageUrl;
  final String? localPath;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final resolved = localPath ?? resolveImageUrl(imageUrl);

    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: resolved == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_photo_alternate_outlined, size: 32),
                    const SizedBox(height: 8),
                    Text(AppStrings.pickProductImage, style: AppTypography.caption),
                  ],
                ),
              )
            : localPath != null
                ? Image.file(File(localPath!), fit: BoxFit.cover, width: double.infinity)
                : CachedNetworkImage(
                    imageUrl: resolved,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  ),
      ),
    );
  }
}

class _SizeDraft {
  _SizeDraft({
    String label = '',
    String price = '',
    String promo = '',
    String detail = '',
  })  : label = TextEditingController(text: label),
        price = TextEditingController(text: price),
        promo = TextEditingController(text: promo),
        detail = TextEditingController(text: detail);

  final TextEditingController label;
  final TextEditingController price;
  final TextEditingController promo;
  final TextEditingController detail;

  void dispose() {
    label.dispose();
    price.dispose();
    promo.dispose();
    detail.dispose();
  }
}
