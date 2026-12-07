import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/home_service_image.dart';
import '../../../shared/widgets/action_feedback.dart';
import '../../../shared/widgets/async_page_body.dart';
import '../../../shared/widgets/image_upload_field.dart';
import '../../../shared/widgets/mutation_button.dart';
import '../../../shared/widgets/page_header.dart';
import '../data/home_service_card_model.dart';
import '../data/settings_model.dart';
import '../data/settings_repository.dart';
import 'settings_screen.dart';

class _TileMeta {
  const _TileMeta({
    required this.keyName,
    required this.title,
    required this.eta,
    required this.tileColor,
    this.badge,
    this.tall = false,
  });

  final String keyName;
  final String title;
  final String eta;
  final Color tileColor;
  final String? badge;
  final bool tall;
}

const _tileBg = Color(0xFFF5F5F7);
const _homeGridHeight = 228.0;
const _homeGap = 10.0;
const _sideTileHeight = (_homeGridHeight - _homeGap) / 2;

const _restaurantsMeta = _TileMeta(
  keyName: 'restaurants',
  title: 'Restoranlar',
  eta: 'Restoranlardan · 25 daq',
  tileColor: _tileBg,
  badge: 'Tez',
  tall: true,
);

const _productsMeta = _TileMeta(
  keyName: 'products',
  title: 'Mahsulotlar',
  eta: '30 daq',
  tileColor: _tileBg,
);

const _flowersMeta = _TileMeta(
  keyName: 'flowers',
  title: 'Gullar',
  eta: '40 daq',
  tileColor: _tileBg,
);

const _cosmeticsMeta = _TileMeta(
  keyName: 'cosmetics',
  title: 'Parfyumeriya',
  eta: '45 daq',
  tileColor: _tileBg,
);

const _pharmacyMeta = _TileMeta(
  keyName: 'pharmacy',
  title: 'Dorixona',
  eta: '35 daq',
  tileColor: _tileBg,
);

const _homeTiles = <_TileMeta>[
  _restaurantsMeta,
  _flowersMeta,
];

const _morePageTiles = <_TileMeta>[
  _productsMeta,
  _cosmeticsMeta,
  _pharmacyMeta,
];

const _moreTopMeta = _TileMeta(
  keyName: 'moreTop',
  title: AppStrings.homeMoreImageTop,
  eta: '',
  tileColor: _tileBg,
);

const _moreBottomMeta = _TileMeta(
  keyName: 'moreBottom',
  title: AppStrings.homeMoreImageBottom,
  eta: '',
  tileColor: _tileBg,
);

class HomeServiceCardsScreen extends ConsumerStatefulWidget {
  const HomeServiceCardsScreen({super.key});

  @override
  ConsumerState<HomeServiceCardsScreen> createState() =>
      _HomeServiceCardsScreenState();
}

class _HomeServiceCardsScreenState
    extends ConsumerState<HomeServiceCardsScreen> {
  HomeServiceCards? _draft;
  final Map<String, TextEditingController> _urlControllers = {};
  bool _saving = false;
  bool _persistAgain = false;
  Timer? _persistTimer;
  String? _message;
  String _selectedKey = 'restaurants';

  @override
  void dispose() {
    _persistTimer?.cancel();
    for (final c in _urlControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _ensureDraft(AdminSettings settings) {
    if (_draft != null) return;
    _draft = settings.homeServiceCards;
    for (final key in HomeServiceCards.keys) {
      final controller = TextEditingController(text: _draft![key].imageUrl);
      controller.addListener(() {
        final url = controller.text.trim();
        final cards = _draft;
        if (cards == null || !mounted) return;
        if (cards[key].imageUrl == url) return;
        setState(() {
          final latest = _draft;
          if (latest == null) return;
          _draft = latest.copyWithKey(
            key,
            latest[key].copyWith(imageUrl: url),
          );
        });
        _schedulePersist();
      });
      _urlControllers[key] = controller;
    }
  }

  void _schedulePersist() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 400), () {
      final settings = ref.read(settingsProvider).valueOrNull;
      if (!mounted || settings == null) return;
      _save(settings, quiet: true);
    });
  }

  Future<void> _save(AdminSettings current, {bool quiet = false}) async {
    final draft = _draft;
    if (draft == null) return;
    if (_saving) {
      _persistAgain = true;
      return;
    }
    setState(() {
      _saving = true;
      if (!quiet) _message = null;
    });
    try {
      var cards = draft;
      for (final key in HomeServiceCards.keys) {
        final field = _urlControllers[key]?.text.trim() ?? '';
        final url = field.isNotEmpty ? field : cards[key].imageUrl.trim();
        cards = cards.copyWithKey(
          key,
          cards[key].copyWith(imageUrl: url),
        );
      }
      final updated = current.copyWith(homeServiceCards: cards);
      final saved =
          await ref.read(settingsRepositoryProvider).updateAdminSettings(updated);
      ref.invalidate(settingsProvider);
      if (!mounted) return;
      final serverCards = saved.homeServiceCards;
      var dropped = false;
      for (final key in HomeServiceCards.keys) {
        final sent = cards[key].imageUrl.trim();
        final got = serverCards[key].imageUrl.trim();
        if (sent.isNotEmpty && got.isEmpty) dropped = true;
      }
      setState(() {
        _draft = dropped ? cards : serverCards;
        _message = dropped ? AppStrings.homeServiceImageNotSaved : AppStrings.saved;
      });
      if (!quiet || dropped) {
        if (dropped) {
          showActionError(context, AppStrings.homeServiceImageNotSaved);
        } else {
          showActionSnackBar(context, AppStrings.saved);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _message = ApiException.formatError(e));
        showActionError(context, e);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
      if (_persistAgain && mounted) {
        _persistAgain = false;
        final settings = ref.read(settingsProvider).valueOrNull;
        if (settings != null) {
          _save(settings, quiet: true);
        }
      }
    }
  }

  void _updateLayout(String key, HomeServiceCardLayout layout) {
    setState(() {
      final current = _draft ?? HomeServiceCards.defaults;
      final url = _urlControllers[key]?.text.trim() ?? '';
      final withImage = url.isNotEmpty
          ? layout.copyWith(imageUrl: url)
          : layout;
      _draft = current.copyWithKey(key, withImage);
    });
    _schedulePersist();
  }

  Widget _imageEditor(HomeServiceCards draft, _TileMeta meta) {
    final layout = draft[meta.keyName];
    final urlController = _urlControllers[meta.keyName]!;
    final selected = _selectedKey == meta.keyName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${AppStrings.edit}: ${meta.title}',
          style: AppTypography.subtitle,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderLight,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ImageUploadField(
                key: ValueKey(meta.keyName),
                imageUrlController: urlController,
                refererPath: '/admin/home-services',
                showSimplePreview: false,
              ),
              const SizedBox(height: 8),
              _SliderRow(
                label: AppStrings.homeServiceWidth,
                value: HomeServiceCardLayout.clampWidth(layout.widthPercent),
                min: 40,
                max: 160,
                onChanged: (v) => _updateLayout(
                  meta.keyName,
                  layout.copyWith(
                    widthPercent: HomeServiceCardLayout.clampWidth(v),
                  ),
                ),
              ),
              _SliderRow(
                label: AppStrings.homeServiceRight,
                value: HomeServiceCardLayout.clampOffset(layout.right),
                min: -80,
                max: 40,
                onChanged: (v) => _updateLayout(
                  meta.keyName,
                  layout.copyWith(
                    right: HomeServiceCardLayout.clampOffset(v),
                  ),
                ),
              ),
              _SliderRow(
                label: AppStrings.homeServiceBottom,
                value: HomeServiceCardLayout.clampOffset(layout.bottom),
                min: -80,
                max: 40,
                onChanged: (v) => _updateLayout(
                  meta.keyName,
                  layout.copyWith(
                    bottom: HomeServiceCardLayout.clampOffset(v),
                  ),
                ),
              ),
              _SliderRow(
                label: AppStrings.homeServiceRotate,
                value: HomeServiceCardLayout.clampRotate(layout.rotate),
                min: -30,
                max: 30,
                onChanged: (v) => _updateLayout(
                  meta.keyName,
                  layout.copyWith(
                    rotate: HomeServiceCardLayout.clampRotate(v),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  _TileMeta get _selectedMeta {
    for (final meta in _homeTiles) {
      if (meta.keyName == _selectedKey) return meta;
    }
    for (final meta in _morePageTiles) {
      if (meta.keyName == _selectedKey) return meta;
    }
    if (_selectedKey == _moreTopMeta.keyName) return _moreTopMeta;
    if (_selectedKey == _moreBottomMeta.keyName) return _moreBottomMeta;
    return _restaurantsMeta;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.homeServiceCardsTitle),
      ),
      body: AsyncPageBody<AdminSettings>(
        asyncValue: async,
        onRefresh: () => ref.refresh(settingsProvider.future),
        dataBuilder: (settings) {
          _ensureDraft(settings);
          final draft = _draft!;
          final editingMore =
              _selectedKey == 'moreTop' || _selectedKey == 'moreBottom';

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              const PageHeader(
                padded: false,
                title: AppStrings.homeServiceCardsTitle,
                subtitle: AppStrings.homeServiceCardsHint,
              ),
              if (_message != null) ...[
                const SizedBox(height: 8),
                Text(
                  _message!,
                  style: AppTypography.bodySmall.copyWith(
                    color: _message == AppStrings.saved
                        ? AppColors.success
                        : AppColors.danger,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(AppStrings.homeServiceLivePreview, style: AppTypography.subtitle),
              const SizedBox(height: 4),
              Text(
                AppStrings.homeServiceLivePreviewHint,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              _ProdLikeGrid(
                cards: draft,
                selectedKey: _selectedKey,
                onSelect: (key) => setState(() => _selectedKey = key),
              ),
              const SizedBox(height: 20),
              if (editingMore) ...[
                _imageEditor(draft, _moreTopMeta),
                const SizedBox(height: 12),
                _imageEditor(draft, _moreBottomMeta),
              ] else
                _imageEditor(draft, _selectedMeta),
              const SizedBox(height: 16),
              MutationButton(
                label: AppStrings.save,
                loading: _saving,
                onPressed: () => _save(settings),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Mirrors the web home: tall restaurants card, flowers, then more services.
class _ProdLikeGrid extends StatelessWidget {
  const _ProdLikeGrid({
    required this.cards,
    required this.selectedKey,
    required this.onSelect,
  });

  final HomeServiceCards cards;
  final String selectedKey;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    final page = screen > 512 ? 512.0 : screen;
    final content = page - 32;
    final moreTile = (content - _homeGap * 2) / 3;

    return LayoutBuilder(
      builder: (context, constraints) {
        final slot = constraints.maxWidth;
        final scale = slot < content ? slot / content : 1.0;
        const belowGrid = 48.0;
        final blockHeight = _homeGridHeight + belowGrid + moreTile;
        return Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: content * scale,
            height: blockHeight * scale,
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.contain,
              child: SizedBox(
                width: content,
                height: blockHeight,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: _homeGridHeight,
                        child: Row(
                          children: [
                            Expanded(
                              child: _tile(
                                _restaurantsMeta,
                                height: _homeGridHeight,
                              ),
                            ),
                            const SizedBox(width: _homeGap),
                            Expanded(
                              child: Column(
                                children: [
                                  _tile(
                                    _flowersMeta,
                                    height: _sideTileHeight,
                                  ),
                                  const SizedBox(height: _homeGap),
                                  Expanded(
                                    child: _MoreServicesTile(
                                      top: cards.moreTop,
                                      bottom: cards.moreBottom,
                                      topSelected: selectedKey == 'moreTop',
                                      bottomSelected:
                                          selectedKey == 'moreBottom',
                                      onSelect: onSelect,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        AppStrings.homeServiceMorePage,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (var i = 0; i < _morePageTiles.length; i++) ...[
                            if (i > 0) const SizedBox(width: _homeGap),
                            SizedBox(
                              width: moreTile,
                              child: _tile(
                                _morePageTiles[i],
                                height: moreTile,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tile(_TileMeta meta, {required double height}) {
    return _ProdTile(
      meta: meta,
      layout: cards[meta.keyName],
      selected: selectedKey == meta.keyName,
      height: height,
      onTap: () => onSelect(meta.keyName),
    );
  }
}

class _MoreServicesTile extends StatelessWidget {
  const _MoreServicesTile({
    required this.top,
    required this.bottom,
    required this.topSelected,
    required this.bottomSelected,
    required this.onSelect,
  });

  final HomeServiceCardLayout top;
  final HomeServiceCardLayout bottom;
  final bool topSelected;
  final bool bottomSelected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final selected = topSelected || bottomSelected;
    return Material(
      color: _tileBg,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onSelect('moreBottom'),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: selected ? 2 : 0,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox(
                width: constraints.maxWidth,
                height: constraints.maxHeight,
                child: Stack(
                  children: [
                    _fanImage(
                      keyName: 'moreTop',
                      layout: top,
                      selected: topSelected,
                      maxWidth: constraints.maxWidth,
                      maxHeight: constraints.maxHeight,
                    ),
                    _fanImage(
                      keyName: 'moreBottom',
                      layout: bottom,
                      selected: bottomSelected,
                      maxWidth: constraints.maxWidth,
                      maxHeight: constraints.maxHeight,
                    ),
                    const Positioned(
                      left: 12,
                      top: 10,
                      right: 8,
                      child: IgnorePointer(
                        child: Text(
                          "Ko'proq xizmatlar",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            color: Color(0xFF18181B),
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 12,
                      bottom: 8,
                      child: IgnorePointer(child: _ArrowBadge()),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _fanImage({
    required String keyName,
    required HomeServiceCardLayout layout,
    required bool selected,
    required double maxWidth,
    required double maxHeight,
  }) {
    final url = layout.imageUrl.trim();
    if (url.isEmpty) return const SizedBox.shrink();
    final imgW = maxWidth * (layout.widthPercent / 100).clamp(0.4, 1.6);
    final imgH = math.min(imgW, maxHeight);
    return Positioned(
      right: layout.right,
      bottom: layout.bottom,
      width: imgW,
      height: imgH,
      child: GestureDetector(
        onTap: () => onSelect(keyName),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Transform.rotate(
            angle: layout.rotate * math.pi / 180,
            child: buildHomeServiceImage(
              url: url,
              fit: BoxFit.contain,
              width: imgW,
              height: imgH,
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrowBadge extends StatelessWidget {
  const _ArrowBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.arrow_forward,
        size: 16,
        color: Color(0xFF27272A),
      ),
    );
  }
}

class _ProdTile extends StatelessWidget {
  const _ProdTile({
    required this.meta,
    required this.layout,
    required this.selected,
    required this.height,
    required this.onTap,
  });

  final _TileMeta meta;
  final HomeServiceCardLayout layout;
  final bool selected;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasImage = layout.imageUrl.trim().isNotEmpty;
    final titleMax = meta.tall ? 0.72 : 0.78;
    final titleSize = meta.tall ? 18.0 : 13.0;
    final etaSize = meta.tall ? 13.0 : 11.0;
    final pad = meta.tall ? 16.0 : 12.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: height,
          decoration: BoxDecoration(
            color: meta.tileColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: selected ? 2 : 0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final imgW = constraints.maxWidth *
                  (layout.widthPercent / 100).clamp(0.4, 1.6);
              return Stack(
                children: [
                  if (hasImage)
                    Positioned(
                      right: layout.right,
                      bottom: layout.bottom,
                      width: imgW,
                      child: Transform.rotate(
                        angle: layout.rotate * math.pi / 180,
                        child: buildHomeServiceImage(
                          url: layout.imageUrl,
                          cardKey: meta.keyName,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.all(pad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: titleMax,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                meta.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: titleSize,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                  color: const Color(0xFF18181B),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                meta.eta,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: etaSize,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFFA1A1AA),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (meta.badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF18181B),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              meta.badge!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppTypography.bodySmall)),
            Text(
              value.round().toString(),
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: (max - min).round(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
