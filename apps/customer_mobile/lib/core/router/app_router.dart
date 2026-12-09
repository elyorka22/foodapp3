import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../l10n/app_strings.dart';
import '../../features/auth/presentation/complete_profile_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/cart/presentation/cart_screen.dart';
import '../../features/checkout/presentation/checkout_details_screen.dart';
import '../../features/checkout/presentation/checkout_delivery_screen.dart';
import '../../features/debug/presentation/network_health_screen.dart';
import '../../features/orders/presentation/order_tracking_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/promotions/presentation/promotions_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/profile/presentation/profile_contact_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/restaurants/presentation/all_restaurants_screen.dart';
import '../../features/restaurants/presentation/category_products_screen.dart';
import '../../features/restaurants/presentation/restaurant_detail_screen.dart';
import '../../features/restaurants/presentation/home_categories_screen.dart';
import '../../features/restaurants/presentation/restaurants_screen.dart';
import '../../features/shell/main_shell_screen.dart';
import '../../features/splash/presentation/splash_page.dart';
import '../../features/booking/presentation/booking_screen.dart';
import '../../features/booking/presentation/booking_venue_screen.dart';
import '../../features/stores/presentation/store_path_screen.dart';
import '../../features/stores/presentation/store_type_directory_screen.dart';
import '../../features/stores/presentation/stores_screen.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final needsPhone = ref.read(authStateProvider.notifier).needsPhoneCompletion;
      final onComplete = state.matchedLocation == AppRoutes.completeProfile;
      if (needsPhone && !onComplete) {
        return AppRoutes.completeProfile;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (_, __) => const CheckoutDetailsScreen(),
        routes: [
          GoRoute(
            path: 'delivery',
            builder: (_, __) => const CheckoutDeliveryScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.completeProfile,
        builder: (_, __) => const CompleteProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.promotions,
        builder: (_, __) => const PromotionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.booking,
        builder: (_, __) => const BookingScreen(),
        routes: [
          GoRoute(
            path: ':slug',
            builder: (_, state) => BookingVenueScreen(
              slug: state.pathParameters['slug']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.networkHealth,
        builder: (_, __) => const NetworkHealthScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.categoryProductsBase}/:slug',
        builder: (_, state) => CategoryProductsScreen(
          slug: state.pathParameters['slug']!,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.orderTrack}/:token',
        builder: (_, state) => OrderTrackingScreen(
          trackingToken: state.pathParameters['token']!,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) =>
            MainShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.restaurants,
                builder: (_, __) => const RestaurantsScreen(),
                routes: [
                  GoRoute(
                    path: 'categories',
                    builder: (_, __) => const HomeCategoriesScreen(),
                  ),
                  GoRoute(
                    path: 'all',
                    builder: (_, __) => const AllRestaurantsScreen(),
                  ),
                  GoRoute(
                    path: ':slug',
                    builder: (_, state) => RestaurantDetailScreen(
                      slug: state.pathParameters['slug']!,
                    ),
                  ),
                ],
              ),
              // Keep bottom nav on store hubs/details (same as web CustomerShell).
              GoRoute(
                path: AppRoutes.stores,
                builder: (_, state) => StoresScreen(
                  initialType: state.uri.queryParameters['type'],
                ),
                routes: [
                  GoRoute(
                    path: 'grocery',
                    builder: (_, __) =>
                        const StoreTypeDirectoryScreen(typeSlug: 'grocery'),
                  ),
                  GoRoute(
                    path: 'flowers',
                    builder: (_, __) =>
                        const StoreTypeDirectoryScreen(typeSlug: 'flowers'),
                  ),
                  GoRoute(
                    path: 'cosmetics',
                    builder: (_, __) => const StoreTypeDirectoryScreen(
                      typeSlug: 'perfume',
                      titleOverride: AppStrings.homeServiceCosmetics,
                    ),
                  ),
                  GoRoute(
                    path: 'perfume',
                    builder: (_, __) =>
                        const StoreTypeDirectoryScreen(typeSlug: 'perfume'),
                  ),
                  GoRoute(
                    path: 'pharmacy',
                    builder: (_, __) =>
                        const StoreTypeDirectoryScreen(typeSlug: 'pharmacy'),
                  ),
                  GoRoute(
                    path: 'gift',
                    builder: (_, __) =>
                        const StoreTypeDirectoryScreen(typeSlug: 'gift'),
                  ),
                  GoRoute(
                    path: 'electronics',
                    builder: (_, __) => const StoreTypeDirectoryScreen(
                      typeSlug: 'electronics',
                    ),
                  ),
                  GoRoute(
                    path: ':slug',
                    builder: (_, state) => StorePathScreen(
                      slug: state.pathParameters['slug']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.cart,
                builder: (_, __) => const CartScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, __) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'login',
                    builder: (_, __) => const LoginScreen(),
                  ),
                  GoRoute(
                    path: 'register',
                    builder: (_, __) => const RegisterScreen(),
                  ),
                  GoRoute(
                    path: 'help',
                    builder: (_, __) => const ProfileContactScreen(
                      kind: ProfileContactKind.help,
                    ),
                  ),
                  GoRoute(
                    path: 'favorites',
                    builder: (_, __) => const FavoritesScreen(),
                  ),
                  GoRoute(
                    path: 'partnership',
                    builder: (_, __) => const ProfileContactScreen(
                      kind: ProfileContactKind.partnership,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text(state.error.toString())),
    ),
  );
});
