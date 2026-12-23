import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Home hero. The video starts after the first frame so launch stays light.
class PizzaHeroBanner extends StatefulWidget {
  const PizzaHeroBanner({super.key});

  @override
  State<PizzaHeroBanner> createState() => _PizzaHeroBannerState();
}

class _PizzaHeroBannerState extends State<PizzaHeroBanner> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _start();
    });
  }

  Future<void> _start() async {
    final controller = VideoPlayerController.asset(
      'assets/videos/pizza-hero-banner.mp4',
    );
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (_) {
      await controller.dispose();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 1,
          child: ready
              ? VideoPlayer(controller)
              : const ColoredBox(color: Colors.white),
        ),
      ),
    );
  }
}
