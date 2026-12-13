import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/action_feedback.dart';
import '../../../shared/widgets/async_page_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/control_list_card.dart';
import '../../../shared/widgets/detail_sheet.dart';
import '../../../shared/widgets/header_action.dart';
import '../../../shared/widgets/image_framing_controls.dart';
import '../../../shared/widgets/image_upload_field.dart';
import '../../../shared/widgets/mutation_button.dart';
import '../../../shared/widgets/page_header.dart';
import '../data/catalog_repository.dart';
import '../data/dish_category_model.dart';

final dishCategoriesProvider =
    FutureProvider.autoDispose<List<ControlDishCategory>>((ref) {
  return ref.watch(catalogRepositoryProvider).fetchDishCategoriesAdmin();
});

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: AppStrings.catalogTitle,
          trailing: HeaderAction(
            label: AppStrings.create,
            onPressed: () {
              showDetailSheet(
                context: context,
                title: AppStrings.addCategory,
                initialChildSize: 0.92,
                builder: (_) => const _CategoryFormSheet(),
              );
            },
          ),
        ),
        const Expanded(child: _CategoriesTab()),
      ],
    );
  }
}

Future<void> _setDishCategoryVisible(
  BuildContext context,
  WidgetRef ref,
  ControlDishCategory category,
  bool visible,
) async {
  try {
    await ref.read(catalogRepositoryProvider).updateDishCategory(
          category.id,
          isActive: visible,
        );
    ref.invalidate(dishCategoriesProvider);
  } catch (e) {
    if (context.mounted) showActionError(context, e);
  }
}

class _CategoriesTab extends ConsumerWidget {
  const _CategoriesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dishCategoriesProvider);

    return AsyncPageBody<List<ControlDishCategory>>(
      asyncValue: async,
      onRefresh: () => ref.refresh(dishCategoriesProvider.future),
      // Always show dataBuilder so "Kategoriya + rasm" stays visible when empty.
      padding: const EdgeInsets.all(AppSpacing.lg),
      dataBuilder: (categories) {
        final rows = [...categories]
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rows.isEmpty)
              Text(
                AppStrings.categoryEmptyHint,
                style: AppTypography.bodySmall,
              )
            else
              Text(
                AppStrings.categoryImageHint,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            const SizedBox(height: 10),
            ...rows.map((c) {
              final visibility = c.isActive
                  ? AppStrings.categoryInCarousel
                  : AppStrings.categoryHidden;
              final subtitle = c.slug.isNotEmpty
                  ? '${c.slug} · $visibility'
                  : visibility;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ControlListCard(
                  leading: _CategoryThumb(category: c),
                  title: c.name,
                  subtitle: subtitle,
                  trailing: Switch(
                    value: c.isActive,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (value) =>
                        _setDishCategoryVisible(context, ref, c, value),
                  ),
                  onTap: () => showDetailSheet(
                    context: context,
                    title: AppStrings.editCategory,
                    initialChildSize: 0.92,
                    builder: (_) => _CategoryFormSheet(category: c),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _CategoryThumb extends StatelessWidget {
  const _CategoryThumb({required this.category});

  final ControlDishCategory category;

  @override
  Widget build(BuildContext context) {
    final url = category.imageUrl?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 44,
        height: 45,
        child: url.isEmpty
            ? const ColoredBox(
                color: Colors.white,
                child: Icon(Icons.category_outlined, size: 22),
              )
            : ColoredBox(
                color: Colors.white,
                child: ProductionFramedImage(
                  url: url,
                  scale: category.framing.imageScale,
                  x: category.framing.imagePositionX,
                  y: category.framing.imagePositionY,
                  mode: ProductionFrameMode.cover,
                ),
              ),
      ),
    );
  }
}

class _CategoryFormSheet extends ConsumerStatefulWidget {
  const _CategoryFormSheet({this.category});

  final ControlDishCategory? category;

  @override
  ConsumerState<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<_CategoryFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _imageUrl;
  late final TextEditingController _sortOrder;
  late ImageFramingValues _framing;
  bool _isActive = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _name = TextEditingController(text: c?.name ?? '');
    _description = TextEditingController(text: c?.description ?? '');
    _imageUrl = TextEditingController(text: c?.imageUrl ?? '');
    _sortOrder = TextEditingController(text: '${c?.sortOrder ?? 0}');
    _framing = c?.framing ?? const ImageFramingValues();
    _isActive = c?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _imageUrl.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      showActionSnackBar(context, 'Nom kamida 2 belgi', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(catalogRepositoryProvider);
      final sortOrder = int.tryParse(_sortOrder.text.trim()) ?? 0;
      final imageUrl = _imageUrl.text.trim();
      final desc = _description.text.trim();
      if (widget.category == null) {
        await repo.createDishCategory(
          name: name,
          description: desc.isEmpty ? null : desc,
          imageUrl: imageUrl.isEmpty ? null : imageUrl,
          imageScale: _framing.imageScale,
          imagePositionX: _framing.imagePositionX,
          imagePositionY: _framing.imagePositionY,
          sortOrder: sortOrder,
          isActive: _isActive,
        );
      } else {
        await repo.updateDishCategory(
          widget.category!.id,
          name: name,
          description: desc,
          imageUrl: imageUrl,
          imageScale: _framing.imageScale,
          imagePositionX: _framing.imagePositionX,
          imagePositionY: _framing.imagePositionY,
          sortOrder: sortOrder,
          isActive: _isActive,
        );
      }
      ref.invalidate(dishCategoriesProvider);
      if (!mounted) return;
      showActionSnackBar(context, AppStrings.actionDone);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final id = widget.category?.id;
    if (id == null) return;
    final ok = await showConfirmDialog(
      context,
      title: AppStrings.delete,
      message: AppStrings.confirmDeleteCategory,
      destructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await ref.read(catalogRepositoryProvider).deleteDishCategory(id);
      ref.invalidate(dishCategoriesProvider);
      if (!mounted) return;
      showActionSnackBar(context, AppStrings.actionDone);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailSheetFooter(
      token: '$_busy-${widget.category != null}',
      footer: Row(
        children: [
          if (widget.category != null) ...[
            Expanded(
              child: MutationButton(
                label: AppStrings.delete,
                filled: false,
                destructive: true,
                loading: _busy,
                onPressed: _busy ? null : _delete,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: MutationButton(
              label: AppStrings.save,
              loading: _busy,
              onPressed: _busy ? null : _save,
            ),
          ),
        ],
      ),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ImageUploadField(
          imageUrlController: _imageUrl,
          enabled: !_busy,
          refererPath: '/admin/restaurants',
          enableFraming: true,
          framingPreviewKind: ImageFramingPreviewKind.dishCategory,
          framing: _framing,
          onFramingChanged: (v) => setState(() => _framing = v),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: AppStrings.categoryName),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _description,
          enabled: !_busy,
          maxLines: 2,
          decoration:
              const InputDecoration(labelText: AppStrings.bannerDescription),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _sortOrder,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration:
              const InputDecoration(labelText: AppStrings.bannerSortOrder),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(AppStrings.categoryInCarousel),
          value: _isActive,
          onChanged: _busy ? null : (v) => setState(() => _isActive = v),
        ),
      ],
      ),
    );
  }
}

