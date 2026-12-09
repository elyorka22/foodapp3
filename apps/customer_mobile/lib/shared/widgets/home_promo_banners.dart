import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/image_framing.dart';
import '../../core/utils/image_url.dart';
import '../models/banner_model.dart';

void openHomeBanner(BuildContext context, String? linkUrl) {
  final href = (linkUrl ?? '').trim();
  if (href.isEmpty) return;
  if (href.startsWith('/')) {
    context.push(AppRoutes.bannerTarget(href));
  } else {
    context.push(AppRoutes.promotions);
  }
}

List<BannerModel> homeBannersForPlacement(
  List<BannerModel> banners,
  bool Function(String placement) keep,
) {
  final list = banners
      .where((b) => resolveImageUrl(b.imageUrl) != null)
      .where((b) => keep(b.placement ?? 'PROMO'))
      .toList()
    ..sort((a, b) => (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0));
  return list;
}

/// Home strip. Same 7:2 shape as the site, and it advances every 5 seconds.
class HomePromoBanners extends StatefulWidget {
  const HomePromoBanners({
    super.key,
    required this.banners,
    this.isLoading = false,
  });

  final List<BannerModel> banners;
  final bool isLoading;

  @override
  State<HomePromoBanners> createState() => _HomePromoBannersState();
}

class _HomePromoBannersState extends State<HomePromoBanners> {
  static const double _aspect = 7 / 2;
  static const double _radius = 24;

  final _page = PageController();
  Timer? _timer;
  int _index = 0;
  bool _paused = false;
  int _count = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  void _arm(int count) {
    _timer?.cancel();
    _count = count;
    if (count < 2 || MediaQuery.disableAnimationsOf(context)) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _paused || !_page.hasClients || _count < 2) return;
      final next = (_index + 1) % _count;
      _page.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final slides = homeBannersForPlacement(widget.banners, (placement) {
      return placement == 'PROMO' || placement == 'HERO';
    });

    if (widget.isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 20),
        child: AspectRatio(
          aspectRatio: _aspect,
          child: ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(_radius)),
            child: ColoredBox(color: AppColors.primarySoft),
          ),
        ),
      );
    }

    if (slides.isEmpty) {
      if (_count != 0) {
        _timer?.cancel();
        _count = 0;
      }
      return const SizedBox.shrink();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _count == slides.length) return;
      _index = 0;
      if (_page.hasClients) _page.jumpToPage(0);
      _arm(slides.length);
    });

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: AspectRatio(
        aspectRatio: _aspect,
        child: Listener(
          onPointerDown: (_) => _paused = true,
          onPointerUp: (_) => _paused = false,
          onPointerCancel: (_) => _paused = false,
          child: PageView.builder(
            controller: _page,
            itemCount: slides.length,
            onPageChanged: (index) {
              _index = index;
              _arm(slides.length);
            },
            itemBuilder: (context, index) {
              final banner = slides[index];
              final src = resolveImageUrl(banner.imageUrl)!;
              final href = (banner.linkUrl ?? '').trim();
              final title = banner.title.trim();

              final slide = ClipRRect(
                borderRadius: BorderRadius.circular(_radius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: AppColors.primarySoft),
                    FramedCoverImage(
                      imageUrl: src,
                      imageScale: banner.imageScale,
                      imagePositionX: banner.imagePositionX,
                      imagePositionY: banner.imagePositionY,
                      error: const ColoredBox(color: AppColors.primarySoft),
                    ),
                    if (title.isNotEmpty) ...[
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Color(0x8C000000),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.subtitle.copyWith(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
              if (href.isEmpty) return slide;
              return GestureDetector(
                onTap: () => openHomeBanner(context, href),
                child: slide,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Wide picks on the ready-meals page. Separate from the home strip.
class DishPicksStrip extends StatelessWidget {
  const DishPicksStrip({super.key, required this.banners});

  final List<BannerModel> banners;

  @override
  Widget build(BuildContext context) {
    final slides = homeBannersForPlacement(
      banners,
      (placement) => placement == 'DISH_PICKS',
    );
    if (slides.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16, bottom: 12),
            child: Text(
              AppStrings.discountsAndPicks,
              style: AppTypography.sectionTitle,
            ),
          ),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: slides.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final banner = slides[index];
                final src = resolveImageUrl(banner.imageUrl)!;
                final title = banner.title.trim();
                return GestureDetector(
                  onTap: () => openHomeBanner(context, banner.linkUrl),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      width: 240,
                      height: 150,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          FramedCoverImage(
                            imageUrl: src,
                            imageScale: banner.imageScale,
                            imagePositionX: banner.imagePositionX,
                            imagePositionY: banner.imagePositionY,
                            error: const ColoredBox(color: AppColors.primarySoft),
                          ),
                          if (title.isNotEmpty) ...[
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Color(0x8C000000),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 8,
                              right: 8,
                              bottom: 8,
                              child: Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
