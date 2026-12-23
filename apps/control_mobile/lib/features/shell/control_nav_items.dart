import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../business_types/data/business_types_repository.dart';
import 'control_vertical_scope.dart';

/// Shell branch indices — MUST match [StatefulShellRoute] order in app_router.
abstract final class ControlBranches {
  static const dashboard = 0;
  static const employees = 1;
  static const businesses = 2;
  static const orders = 3;
  static const catalog = 4;
  static const promotions = 5;
  static const push = 6;
  static const couriers = 7;
  static const customers = 8;
  static const cities = 9;
  static const deliveryZones = 10;
  static const businessTypes = 11;
  static const booking = 12;
  static const settings = 13;
  static const audit = 14;
  static const helpRequests = 15;
}

class ControlNavEntry {
  const ControlNavEntry({
    required this.id,
    required this.label,
    required this.icon,
    required this.branchIndex,
    this.scope = ControlVerticalScope.all,
    this.catalogIntent,
    this.mobile = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final int branchIndex;
  final ControlVerticalScope scope;
  final CatalogNavIntent? catalogIntent;

  /// Shown in mobile bottom navigation when true.
  final bool mobile;
}

class ControlNavSection {
  const ControlNavSection({
    required this.label,
    required this.entries,
    this.icon = Icons.folder_outlined,
    this.alwaysGroup = false,
  });

  final String label;
  final IconData icon;
  final List<ControlNavEntry> entries;

  /// Keep a named group even when the only child is the list.
  final bool alwaysGroup;
}

/// Flat mobile bottom destinations (stable order).
const controlMobileNavEntries = <ControlNavEntry>[
  ControlNavEntry(
    id: 'mobile-dashboard',
    label: AppStrings.navDashboard,
    icon: Icons.grid_view_rounded,
    branchIndex: ControlBranches.dashboard,
    mobile: true,
  ),
  ControlNavEntry(
    id: 'mobile-businesses',
    label: AppStrings.navBusinesses,
    icon: Icons.storefront_outlined,
    branchIndex: ControlBranches.businesses,
    mobile: true,
  ),
  ControlNavEntry(
    id: 'mobile-orders',
    label: AppStrings.navOrders,
    icon: Icons.receipt_long_outlined,
    branchIndex: ControlBranches.orders,
    mobile: true,
  ),
  ControlNavEntry(
    id: 'mobile-catalog',
    label: AppStrings.navCatalog,
    icon: Icons.category_outlined,
    branchIndex: ControlBranches.catalog,
    catalogIntent: CatalogNavIntent.dishCategories,
    mobile: true,
  ),
  ControlNavEntry(
    id: 'mobile-help',
    label: AppStrings.navHelpRequests,
    icon: Icons.support_agent_outlined,
    branchIndex: ControlBranches.helpRequests,
    mobile: true,
  ),
];

ControlNavEntry _entry({
  required String id,
  required String label,
  required IconData icon,
  required int branch,
  ControlVerticalScope scope = ControlVerticalScope.all,
  CatalogNavIntent? catalogIntent,
  bool mobile = false,
}) {
  return ControlNavEntry(
    id: id,
    label: label,
    icon: icon,
    branchIndex: branch,
    scope: scope,
    catalogIntent: catalogIntent,
    mobile: mobile,
  );
}

List<ControlNavEntry> _verticalEntries({
  required String prefix,
  required ControlVerticalScope scope,
  required bool restaurant,
  bool sharedCatalog = false,
  bool showProducts = true,
  bool showCategories = true,
}) {
  return [
    _entry(
      id: '$prefix-list',
      label: AppStrings.navList,
      icon: Icons.storefront_outlined,
      branch: ControlBranches.businesses,
      scope: scope,
    ),
    if (showCategories)
      _entry(
        id: '$prefix-categories',
        label: restaurant
            ? AppStrings.navDishCategories
            : AppStrings.navStoreCategories,
        icon: Icons.sell_outlined,
        branch: ControlBranches.catalog,
        scope: scope,
        catalogIntent: restaurant
            ? CatalogNavIntent.dishCategories
            : CatalogNavIntent.storeCategories,
      ),
    if (!restaurant && showProducts)
      _entry(
        id: '$prefix-products',
        label: sharedCatalog
            ? AppStrings.sharedCatalogTitle
            : AppStrings.navStoreProducts,
        icon: Icons.inventory_2_outlined,
        branch: ControlBranches.catalog,
        scope: scope,
        catalogIntent: CatalogNavIntent.products,
      ),
  ];
}

/// Sidebar / drawer: Dashboard → Restoranlar → each store type → ops…
List<ControlNavSection> buildControlNavSections(
  List<ControlBusinessType> businessTypes,
) {
  final marketplace = businessTypes.where(isMarketplaceBusinessType).toList()
    ..sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      if (byOrder != 0) return byOrder;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

  return [
    ControlNavSection(
      label: AppStrings.navGroupManagement,
      entries: [
        _entry(
          id: 'dashboard',
          label: AppStrings.navDashboard,
          icon: Icons.grid_view_rounded,
          branch: ControlBranches.dashboard,
          mobile: true,
        ),
      ],
    ),
    ControlNavSection(
      label: AppStrings.navGroupRestaurants,
      icon: Icons.restaurant_outlined,
      alwaysGroup: true,
      entries: _verticalEntries(
        prefix: 'restaurant',
        scope: ControlVerticalScope.restaurant,
        restaurant: true,
      ),
    ),
    for (final type in marketplace)
      ControlNavSection(
        label: type.name,
        icon: Icons.storefront_outlined,
        alwaysGroup: true,
        entries: _verticalEntries(
          prefix: 'type-${type.slug ?? type.id}',
          scope: ControlVerticalScope.marketplace(type),
          restaurant: false,
          sharedCatalog: type.menuMode == 'SHARED_CATALOG',
          showProducts: _showsProductTab(type.slug, type.name),
          showCategories: _showsCategoryTab(type.slug, type.name),
        ),
      ),
    ControlNavSection(
      label: AppStrings.navGroupOpsOrders,
      entries: [
        _entry(
          id: 'orders-all',
          label: AppStrings.navAllOrders,
          icon: Icons.receipt_long_outlined,
          branch: ControlBranches.orders,
          mobile: true,
        ),
      ],
    ),
    ControlNavSection(
      label: AppStrings.navGroupOps,
      icon: Icons.hub_outlined,
      entries: [
        _entry(
          id: 'couriers',
          label: AppStrings.navCouriers,
          icon: Icons.delivery_dining_outlined,
          branch: ControlBranches.couriers,
        ),
        _entry(
          id: 'customers',
          label: AppStrings.navCustomers,
          icon: Icons.people_outline,
          branch: ControlBranches.customers,
        ),
        _entry(
          id: 'employees',
          label: AppStrings.navEmployees,
          icon: Icons.badge_outlined,
          branch: ControlBranches.employees,
        ),
        _entry(
          id: 'booking',
          label: AppStrings.navBooking,
          icon: Icons.event_seat_outlined,
          branch: ControlBranches.booking,
        ),
        _entry(
          id: 'help-requests',
          label: AppStrings.navHelpRequests,
          icon: Icons.support_agent_outlined,
          branch: ControlBranches.helpRequests,
          mobile: true,
        ),
      ],
    ),
    ControlNavSection(
      label: AppStrings.navGroupGrowth,
      icon: Icons.campaign_outlined,
      entries: [
        _entry(
          id: 'banners',
          label: AppStrings.navBanners,
          icon: Icons.image_outlined,
          branch: ControlBranches.promotions,
        ),
        _entry(
          id: 'promotions',
          label: AppStrings.navPromotions,
          icon: Icons.campaign_outlined,
          branch: ControlBranches.promotions,
        ),
        _entry(
          id: 'push',
          label: AppStrings.navPush,
          icon: Icons.notifications_active_outlined,
          branch: ControlBranches.push,
        ),
      ],
    ),
    ControlNavSection(
      label: AppStrings.navGroupPlatform,
      icon: Icons.apartment_outlined,
      entries: [
        _entry(
          id: 'cities',
          label: AppStrings.navCities,
          icon: Icons.location_city_outlined,
          branch: ControlBranches.cities,
        ),
        _entry(
          id: 'zones',
          label: AppStrings.navDeliveryZones,
          icon: Icons.map_outlined,
          branch: ControlBranches.deliveryZones,
        ),
        _entry(
          id: 'business-types',
          label: AppStrings.navBusinessTypes,
          icon: Icons.apartment_outlined,
          branch: ControlBranches.businessTypes,
        ),
      ],
    ),
    ControlNavSection(
      label: AppStrings.navGroupSystem,
      icon: Icons.settings_outlined,
      entries: [
        _entry(
          id: 'settings',
          label: AppStrings.navSettings,
          icon: Icons.settings_outlined,
          branch: ControlBranches.settings,
        ),
        _entry(
          id: 'audit',
          label: AppStrings.navAudit,
          icon: Icons.policy_outlined,
          branch: ControlBranches.audit,
        ),
      ],
    ),
  ];
}

bool _isLocalServices(String? slug, String? name) {
  if ((slug ?? '').toLowerCase() == 'local') return true;
  return (name ?? '').toLowerCase().contains('mahalliy');
}

/// Flowers and local shops edit products inside each place, not on a shared tab.
bool _showsProductTab(String? slug, String? name) {
  if (_isLocalServices(slug, name)) return false;
  return (slug ?? '').toLowerCase() != 'flowers';
}

/// Local shops create their own categories in the business app.
bool _showsCategoryTab(String? slug, String? name) {
  return !_isLocalServices(slug, name);
}
