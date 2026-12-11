import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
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
  });

  final String businessId;
  final ProductModel? existing;
  final bool isStore;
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
  final _picker = ImagePicker();
  final List<_SizeDraft> _sizes = [];

  bool _loading = false;
  bool _initialized = false;
  bool _isStore = false;
  bool _isAvailable = true;
  bool _useSizes = false;
  String? _error;
  String? _categoryId;
  String? _imageUrl;
  String? _localImagePath;
  List<CategoryModel> _categories = [];

  bool get _isEdit => widget.args.existing != null;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    for (final row in _sizes) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final existing = widget.args.existing;
    _isStore = widget.args.isStore;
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

    if (existing != null) {
      _name.text = existing.name;
      _description.text = existing.description ?? '';
      _price.text = existing.price.toString();
      _isAvailable = existing.isAvailable;
      _categoryId = existing.categoryId;
      _imageUrl = existing.imageUrl;
      if (existing.sizes.length >= 2) {
        _useSizes = true;
        for (final size in existing.sizes) {
          _sizes.add(_SizeDraft(
            label: size.label,
            price: size.price.toString(),
            detail: size.detail ?? '',
          ));
        }
      }
    }

    if (mounted) setState(() => _initialized = true);
  }

  @override
  void initState() {
    super.initState();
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
    if (!_isStore && _useSizes) {
      for (final row in _sizes) {
        final label = row.label.text.trim();
        final rowPrice = num.tryParse(row.price.text.trim());
        if (label.isEmpty || rowPrice == null) {
          _showError(AppStrings.sizeRowInvalid);
          return;
        }
        final detail = row.detail.text.trim();
        sizeModels.add(ProductSizeModel(
          label: label,
          price: rowPrice,
          detail: detail.isEmpty ? null : detail,
        ));
      }
      if (sizeModels.length < 2) {
        _showError(AppStrings.sizesNeedTwo);
        return;
      }
      var lowest = sizeModels.first.price;
      for (final size in sizeModels) {
        if (size.price < lowest) lowest = size.price;
      }
      price = lowest;
    } else {
      final typed = num.tryParse(_price.text.trim());
      if (typed == null) return;
      price = typed;
    }
    if (_categoryId == null || _categoryId!.isEmpty) {
      _showError(_isStore ? AppStrings.selectStoreCategory : AppStrings.selectDishCategory);
      return;
    }

    setState(() => _loading = true);
    try {
      final repo = ref.read(productsRepositoryProvider);
      final product = ProductModel(
        id: widget.args.existing?.id,
        name: name,
        price: price,
        description: _description.text.trim(),
        sizes: sizeModels,
        isAvailable: _isAvailable,
        dishCategoryId: _isStore ? null : _categoryId,
        productCategoryId: _isStore ? _categoryId : null,
        slug: widget.args.existing?.slug,
      );

      ProductModel saved;
      if (_isEdit) {
        saved = await repo.updateProduct(product, isStore: _isStore);
      } else {
        saved = await repo.createProduct(
          product,
          widget.args.businessId,
          isStore: _isStore,
        );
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
                      decoration: const InputDecoration(labelText: AppStrings.productPrice),
                    ),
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
                                decoration: const InputDecoration(labelText: AppStrings.productPrice),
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
  _SizeDraft({String label = '', String price = '', String detail = ''})
      : label = TextEditingController(text: label),
        price = TextEditingController(text: price),
        detail = TextEditingController(text: detail);

  final TextEditingController label;
  final TextEditingController price;
  final TextEditingController detail;

  void dispose() {
    label.dispose();
    price.dispose();
    detail.dispose();
  }
}
