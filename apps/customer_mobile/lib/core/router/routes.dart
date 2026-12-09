abstract final class AppRoutes {
  static const splash = '/';
  static const restaurants = '/restaurants';
  static const allRestaurants = '/restaurants/all';
  static const stores = '/stores';
  static const storesGrocery = '/stores/grocery';
  static const storesFlowers = '/stores/flowers';
  static const storesCosmetics = '/stores/cosmetics';
  static const cart = '/cart';
  static const profile = '/profile';
  static const profileHelp = '/profile/help';
  static const profilePartnership = '/profile/partnership';
  static const favorites = '/profile/favorites';
  static const checkout = '/checkout';
  static const checkoutDelivery = '/checkout/delivery';
  static const completeProfile = '/complete-profile';
  static const orderTrack = '/track';
  static const notifications = '/notifications';
  static const promotions = '/promotions';
  static const booking = '/booking';
  static const networkHealth = '/network-health';
  static const categoryProductsBase = '/categories';
  static const homeCategories = '/restaurants/categories';
  static String categoryProducts(String slug) => '$categoryProductsBase/$slug';
  static String storesWithType(String type) => '$stores?type=$type';
  static String storeDetail(String slug) => '$stores/$slug';

  /// Web shop pages live at /shops/:slug. The app route is /stores/:slug.
  static String bannerTarget(String href) {
    if (href.startsWith('/shops/')) {
      return '$stores/${href.substring('/shops/'.length)}';
    }
    return href;
  }
}
