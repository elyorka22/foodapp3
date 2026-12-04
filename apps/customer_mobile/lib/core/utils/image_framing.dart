import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// CSS-like framing: focal point + zoom (matches web categoryImageStyle).
BoxDecoration? imageFramingDecoration({
  required String? imageUrl,
  int? imageScale,
  int? imagePositionX,
  int? imagePositionY,
  BoxFit fit = BoxFit.cover,
  Color letterboxColor = Colors.white,
}) {
  if (imageUrl == null || imageUrl.isEmpty) return null;
  final x = _clamp(imagePositionX ?? 50, 0, 100) / 100;
  final y = _clamp(imagePositionY ?? 50, 0, 100) / 100;
  return BoxDecoration(
    color: fit == BoxFit.contain ? letterboxColor : null,
    image: DecorationImage(
      image: NetworkImage(imageUrl),
      fit: fit,
      alignment: Alignment(x * 2 - 1, y * 2 - 1),
    ),
  );
}

/// Widget overlay scale. Use [fit] `BoxFit.contain` for photos that should stay whole.
/// Cover photos that must zoom out below 100% should use [FramedCoverImage].
Widget applyImageFraming({
  required Widget child,
  int? imageScale,
  int? imagePositionX,
  int? imagePositionY,
  BoxFit fit = BoxFit.cover,
  Color letterboxColor = Colors.white,
}) {
  final scale = _clamp(imageScale ?? 100, 50, 200) / 100;
  final x = _clamp(imagePositionX ?? 50, 0, 100) / 100;
  final y = _clamp(imagePositionY ?? 50, 0, 100) / 100;

  Widget framed = child;
  if (scale != 1.0) {
    framed = Transform.scale(
      scale: scale,
      alignment: Alignment(x * 2 - 1, y * 2 - 1),
      child: child,
    );
  }

  return ColoredBox(
    color: fit == BoxFit.contain ? letterboxColor : Colors.transparent,
    child: ClipRect(child: framed),
  );
}

/// 100% fills the frame like BoxFit.cover. Lower values draw the photo smaller
/// so the parts that were cut off fit inside the frame.
class FramedCoverImage extends StatefulWidget {
  const FramedCoverImage({
    super.key,
    required this.imageUrl,
    this.imageScale,
    this.imagePositionX,
    this.imagePositionY,
    this.error,
  });

  final String imageUrl;
  final int? imageScale;
  final int? imagePositionX;
  final int? imagePositionY;
  final Widget? error;

  @override
  State<FramedCoverImage> createState() => _FramedCoverImageState();
}

class _FramedCoverImageState extends State<FramedCoverImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  int? _imageWidth;
  int? _imageHeight;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  @override
  void didUpdateWidget(FramedCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) _listen();
  }

  void _listen() {
    if (_listener != null) {
      _stream?.removeListener(_listener!);
    }
    _failed = false;
    final stream = NetworkImage(widget.imageUrl).resolve(
      createLocalImageConfiguration(context),
    );
    final listener = ImageStreamListener(
      (info, _) {
        if (!mounted) return;
        setState(() {
          _imageWidth = info.image.width;
          _imageHeight = info.image.height;
        });
      },
      onError: (_, __) {
        if (!mounted) return;
        setState(() => _failed = true);
      },
    );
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
    if (_failed) return widget.error ?? const SizedBox.shrink();
    final imageW = _imageWidth;
    final imageH = _imageHeight;
    if (imageW == null || imageH == null || imageW == 0 || imageH == 0) {
      return const SizedBox.expand();
    }
    return LayoutBuilder(
      builder: (context, box) {
        final frameW = box.maxWidth;
        final frameH = box.maxHeight;
        final user = _clamp(widget.imageScale ?? 100, 50, 200) / 100;
        final px = _clamp(widget.imagePositionX ?? 50, 0, 100) / 100;
        final py = _clamp(widget.imagePositionY ?? 50, 0, 100) / 100;
        final coverW = frameW / imageW;
        final coverH = frameH / imageH;
        final cover = coverW > coverH ? coverW : coverH;
        final drawW = imageW * cover * user;
        final drawH = imageH * cover * user;
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: frameW * px - drawW * px,
              top: frameH * py - drawH * py,
              width: drawW,
              height: drawH,
              child: CachedNetworkImage(
                imageUrl: widget.imageUrl,
                fit: BoxFit.fill,
                width: drawW,
                height: drawH,
                errorWidget: (_, __, ___) =>
                    widget.error ?? const SizedBox.shrink(),
              ),
            ),
          ],
        );
      },
    );
  }
}

int _clamp(int value, int min, int max) {
  if (value < min) return min;
  if (value > max) return max;
  return value;
}
