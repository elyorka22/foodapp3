import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

class ImageFramingValues {
  const ImageFramingValues({
    this.imageScale = 100,
    this.imagePositionX = 50,
    this.imagePositionY = 50,
  });

  final int imageScale;
  final int imagePositionX;
  final int imagePositionY;

  ImageFramingValues copyWith({
    int? imageScale,
    int? imagePositionX,
    int? imagePositionY,
  }) {
    return ImageFramingValues(
      imageScale: imageScale ?? this.imageScale,
      imagePositionX: imagePositionX ?? this.imagePositionX,
      imagePositionY: imagePositionY ?? this.imagePositionY,
    );
  }

  /// 100% fills the frame. Lower values shrink the photo so more of it fits.
  /// 50% is the smallest the server accepts.
  static int clampScale(int? v) => (v ?? 100).clamp(50, 200);
  static int clampPos(int? v) => (v ?? 50).clamp(0, 100);
}

/// Which live UI surface the framing preview should match.
enum ImageFramingPreviewKind {
  /// Home strip: page padding 16, aspect 7:2, radius 24.
  homeBanner,

  /// Restaurant menu: page padding 12, height 144, radius 24.
  restaurantMenuBanner,

  /// Store menu: page padding 16, height 112, radius 24.
  storeMenuBanner,

  /// Store menu category tile: 3 columns, aspect 1:1.05, pan crop, radius 20.
  storeCategoryTile,

  /// Cuisine circle on the restaurants page: 56×56, cover.
  dishCategory,

  /// Ready-meals "Chegirmalar va to'plamlar" tile: 136×136 square, cover.
  dishPicks,
}

/// How production places the photo inside the frame.
enum ProductionFrameMode { cover, contain, pan }

/// Same crop as the customer web/app: focal point + zoom.
///
/// 100% matches cover. Below 100% the whole photo is drawn smaller, so the
/// parts that cover used to cut off come back into the frame.
class ProductionFramedImage extends StatefulWidget {
  const ProductionFramedImage({
    super.key,
    required this.url,
    required this.scale,
    required this.x,
    required this.y,
    required this.mode,
  });

  final String url;
  final int scale;
  final int x;
  final int y;
  final ProductionFrameMode mode;

  @override
  State<ProductionFramedImage> createState() => _ProductionFramedImageState();
}

class _ProductionFramedImageState extends State<ProductionFramedImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  int? _imageWidth;
  int? _imageHeight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  @override
  void didUpdateWidget(ProductionFramedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.mode != widget.mode) {
      _listen();
    }
  }

  void _listen() {
    if (widget.mode == ProductionFrameMode.pan) return;
    if (_listener != null) {
      _stream?.removeListener(_listener!);
    }
    final stream = NetworkImage(widget.url).resolve(
      createLocalImageConfiguration(context),
    );
    final listener = ImageStreamListener((info, _) {
      if (!mounted) return;
      setState(() {
        _imageWidth = info.image.width;
        _imageHeight = info.image.height;
      });
    });
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  @override
  void dispose() {
    if (_listener != null) {
      _stream?.removeListener(_listener!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mode == ProductionFrameMode.pan) return _pan();
    return LayoutBuilder(
      builder: (context, box) {
        final imageW = _imageWidth;
        final imageH = _imageHeight;
        if (imageW == null || imageH == null || imageW == 0 || imageH == 0) {
          return const Center(
            child: Icon(Icons.image_outlined, color: AppColors.textMuted),
          );
        }
        final frameW = box.maxWidth;
        final frameH = box.maxHeight;
        final user = ImageFramingValues.clampScale(widget.scale) / 100;
        final px = ImageFramingValues.clampPos(widget.x) / 100;
        final py = ImageFramingValues.clampPos(widget.y) / 100;
        final cover = _larger(frameW / imageW, frameH / imageH);
        final drawW = imageW * cover * user;
        final drawH = imageH * cover * user;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: frameW * px - drawW * px,
              top: frameH * py - drawH * py,
              width: drawW,
              height: drawH,
              child: Image.network(
                widget.url,
                fit: BoxFit.fill,
                width: drawW,
                height: drawH,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  double _larger(double a, double b) => a > b ? a : b;

  Widget _pan() {
    final s = ImageFramingValues.clampScale(widget.scale) / 100;
    final px = ImageFramingValues.clampPos(widget.x) / 100;
    final py = ImageFramingValues.clampPos(widget.y) / 100;
    return LayoutBuilder(
      builder: (context, box) {
        final bw = box.maxWidth;
        final bh = box.maxHeight;
        final w = bw * s;
        final h = bh * s;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: bw * px - w / 2,
              top: bh * py - h / 2,
              width: w,
              height: h,
              child: Image.network(
                widget.url,
                fit: BoxFit.cover,
                width: w,
                height: h,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Preview + sliders. Pass [previewKind] so the box matches production.
class ImageFramingControls extends StatelessWidget {
  const ImageFramingControls({
    super.key,
    required this.imageUrl,
    required this.values,
    required this.onChanged,
    this.enabled = true,
    this.previewKind = ImageFramingPreviewKind.homeBanner,
  });

  final String? imageUrl;
  final ImageFramingValues values;
  final ValueChanged<ImageFramingValues> onChanged;
  final bool enabled;
  final ImageFramingPreviewKind previewKind;

  /// Customer web column is `max-w-lg` (512). Phones use the real screen width.
  static const double _pageMax = 512;

  @override
  Widget build(BuildContext context) {
    final scale = ImageFramingValues.clampScale(values.imageScale);
    final x = ImageFramingValues.clampPos(values.imagePositionX);
    final y = ImageFramingValues.clampPos(values.imagePositionY);
    final url = imageUrl?.trim();
    final hasImage = url != null && url.isNotEmpty;
    final isStoreTile =
        previewKind == ImageFramingPreviewKind.storeCategoryTile;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isStoreTile
                ? AppStrings.storeCategoryImageFraming
                : AppStrings.bannerImageFraming,
            style: AppTypography.subtitle,
          ),
          const SizedBox(height: 8),
          _LivePreview(
            kind: previewKind,
            hasImage: hasImage,
            url: url,
            scale: scale,
            x: x,
            y: y,
          ),
          const SizedBox(height: 8),
          _SliderRow(
            label: AppStrings.bannerImageScale,
            valueLabel: '$scale%',
            value: scale.toDouble(),
            min: 50,
            max: 200,
            enabled: enabled,
            onChanged: (v) => onChanged(
              values.copyWith(imageScale: v.round()),
            ),
          ),
          _SliderRow(
            label: AppStrings.bannerImagePosX,
            valueLabel: '$x%',
            value: x.toDouble(),
            min: 0,
            max: 100,
            enabled: enabled,
            onChanged: (v) => onChanged(
              values.copyWith(imagePositionX: v.round()),
            ),
          ),
          _SliderRow(
            label: AppStrings.bannerImagePosY,
            valueLabel: '$y%',
            value: y.toDouble(),
            min: 0,
            max: 100,
            enabled: enabled,
            onChanged: (v) => onChanged(
              values.copyWith(imagePositionY: v.round()),
            ),
          ),
        ],
      ),
    );
  }
}

class _LivePreview extends StatelessWidget {
  const _LivePreview({
    required this.kind,
    required this.hasImage,
    required this.url,
    required this.scale,
    required this.x,
    required this.y,
  });

  final ImageFramingPreviewKind kind;
  final bool hasImage;
  final String? url;
  final int scale;
  final int x;
  final int y;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    final page = screen > ImageFramingControls._pageMax
        ? ImageFramingControls._pageMax
        : screen;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The sheet scrolls, so this box must have a real height. An
        // OverflowBox here asks for infinite height and breaks the form.
        final frame = _frameFor(kind, constraints.maxWidth, page);
        return Align(
          alignment: Alignment.center,
          child: Container(
            width: frame.width,
            height: frame.height,
            decoration: BoxDecoration(
              color: frame.color,
              borderRadius: BorderRadius.circular(frame.radius),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? ProductionFramedImage(
                    url: url!,
                    scale: scale,
                    x: x,
                    y: y,
                    mode: frame.mode,
                  )
                : const Center(
                    child: Icon(
                      Icons.image_outlined,
                      color: AppColors.textMuted,
                    ),
                  ),
          ),
        );
      },
    );
  }

  /// Sizes match the customer web column, then shrink only if the editor is narrower.
  _Frame _frameFor(ImageFramingPreviewKind kind, double maxWidth, double page) {
    switch (kind) {
      case ImageFramingPreviewKind.homeBanner:
        final content = page - 32;
        final width = _fit(maxWidth, content);
        return _Frame(
          width: width,
          height: width * 2 / 7,
          radius: 24,
          color: const Color(0xFFE4E4E7),
          mode: ProductionFrameMode.cover,
        );
      case ImageFramingPreviewKind.restaurantMenuBanner:
        final content = page - 24;
        final width = _fit(maxWidth, content);
        return _Frame(
          width: width,
          height: width * 144 / content,
          radius: 24,
          color: const Color(0xFFE4E4E7),
          mode: ProductionFrameMode.cover,
        );
      case ImageFramingPreviewKind.storeMenuBanner:
        final content = page - 32;
        final width = _fit(maxWidth, content);
        return _Frame(
          width: width,
          height: width * 112 / content,
          radius: 24,
          color: const Color(0xFFE4E4E7),
          mode: ProductionFrameMode.cover,
        );
      case ImageFramingPreviewKind.storeCategoryTile:
        final tile = (page - 32 - 20) / 3;
        final width = _fit(maxWidth, tile);
        return _Frame(
          width: width,
          height: width * 1.05,
          radius: 20,
          color: Colors.white,
          mode: ProductionFrameMode.pan,
        );
      case ImageFramingPreviewKind.dishCategory:
        return const _Frame(
          width: 56,
          height: 56,
          radius: 28,
          color: Colors.transparent,
          mode: ProductionFrameMode.cover,
        );
      case ImageFramingPreviewKind.dishPicks:
        final width = _fit(maxWidth, 136);
        return _Frame(
          width: width,
          height: width,
          radius: 18,
          color: const Color(0xFFE4E4E7),
          mode: ProductionFrameMode.cover,
        );
    }
  }

  double _fit(double maxWidth, double phoneWidth) {
    if (maxWidth <= 0) return phoneWidth;
    return maxWidth < phoneWidth ? maxWidth : phoneWidth;
  }
}

class _Frame {
  const _Frame({
    required this.width,
    required this.height,
    required this.radius,
    required this.color,
    required this.mode,
  });

  final double width;
  final double height;
  final double radius;
  final Color color;
  final ProductionFrameMode mode;
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.enabled,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppTypography.bodySmall)),
            Text(valueLabel, style: AppTypography.bodySmall),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: (max - min).round(),
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ],
    );
  }
}
