/// Banner placements aligned with the customer web.
abstract final class BannerPlacement {
  /// Home offers carousel.
  static const canonicalHome = 'PROMO';

  /// Ready-meals page: «Chegirmalar va to‘plamlar». Not shown on the home strip.
  static const dishPicks = 'DISH_PICKS';

  /// Menu banner. Not shown on the home strip.
  static const businessMenu = 'HOME_SIDE_BOTTOM';

  /// Placements that appear on the home carousel (incl. legacy).
  static const homeVisible = {
    'PROMO',
    'HERO',
    'HOME_MAIN',
    'HOME_SIDE_TOP',
  };

  static const legacyStoreStrip = 'HOME_SIDE_BOTTOM';

  static bool isHomeVisible(String? raw) {
    final p = (raw ?? '').trim().toUpperCase();
    if (p.isEmpty) return true;
    return homeVisible.contains(p);
  }

  static String labelUz(String? raw) {
    final p = (raw ?? '').trim().toUpperCase();
    switch (p) {
      case 'DISH_PICKS':
        return 'Chegirmalar va to‘plamlar';
      case 'HOME_SIDE_BOTTOM':
        return 'Biznes menyusi';
      case 'PROMO':
      case 'HERO':
      case 'HOME_MAIN':
      case 'HOME_SIDE_TOP':
      case '':
        return 'Bosh sahifa banneri';
      default:
        return 'Bosh sahifa banneri';
    }
  }

  static String normalizeForSave(String? raw) {
    final p = (raw ?? '').trim().toUpperCase();
    if (p == dishPicks) return dishPicks;
    if (p == legacyStoreStrip) return legacyStoreStrip;
    return canonicalHome;
  }
}
