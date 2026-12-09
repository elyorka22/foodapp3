abstract final class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const notifications = '/notifications';

  static const restaurantHome = '/restaurant';
  static const restaurantHistory = '/restaurant/history';
  static const restaurantMenu = '/restaurant/menu';
  static const restaurantStats = '/restaurant/stats';
  static const restaurantProfile = '/restaurant/profile';
  static String restaurantOrderDetail(String id) => '/restaurant/orders/$id';
  static String restaurantReceipt(String id) => '/restaurant/orders/$id/receipt';
  static const ownerPlace = '/restaurant/place';
  static const ownerSchedule = '/restaurant/schedule';
  static const ownerMoney = '/restaurant/money';
  static const ownerReviews = '/restaurant/reviews';
  static const ownerStaff = '/restaurant/staff';
  static const ownerBranches = '/restaurant/branches';
  static const ownerOffers = '/restaurant/offers';

  static const managerHome = '/manager';
  static const managerHistory = '/manager/history';
  static String managerOrderDetail(String id) => '/manager/orders/$id';
  static const managerRestaurants = '/manager/restaurants';
  static const managerStores = '/manager/stores';
  static const managerCouriers = '/manager/couriers';
  static const managerProfile = '/manager/profile';
  static const managerHelp = '/manager/help';

  static const managerRestaurantNew = '/manager/restaurants/new';
  static String managerRestaurantEdit(String id) => '/manager/restaurants/$id/edit';
  static String managerRestaurantMenu(String id) => '/manager/restaurants/$id/menu';
  static const productForm = '/product-form';
  static const managerCourierNew = '/manager/couriers/new';
}
