import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/manager/presentation/manager_courier_form_screen.dart';
import '../../features/manager/presentation/help_requests_screen.dart';
import '../../features/manager/presentation/manager_couriers_screen.dart';
import '../../features/manager/presentation/manager_order_detail_screen.dart';
import '../../features/manager/presentation/manager_order_history_screen.dart';
import '../../features/manager/presentation/manager_orders_screen.dart';
import '../../features/manager/presentation/manager_restaurant_form_screen.dart';
import '../../features/manager/presentation/manager_restaurants_screen.dart' show ManagerRestaurantsScreen, ManagerStoresScreen;
import '../../features/menu/presentation/menu_screen.dart';
import '../../features/restaurant/presentation/owner_tools_screens.dart';
import '../../features/menu/presentation/product_form_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/shell/manager_shell_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      if (auth.isLoading) return null;

      final user = auth.valueOrNull;
      final location = state.matchedLocation;
      final onLogin = location == AppRoutes.login;
      final onSplash = location == AppRoutes.splash;

      if (user != null) {
        if (onLogin || onSplash) return AppRoutes.managerHome;
        return null;
      }

      if (!onLogin && !onSplash) return AppRoutes.login;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.productForm,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is ProductFormArgs) {
            return ProductFormScreen(args: extra);
          }
          return const Scaffold(body: Center(child: Text('Invalid product form')));
        },
      ),
      GoRoute(
        path: AppRoutes.managerRestaurantNew,
        builder: (_, __) => const ManagerRestaurantFormScreen(),
      ),
      GoRoute(
        path: '/manager/restaurants/:id/edit',
        builder: (_, state) => ManagerRestaurantFormScreen(
          restaurantId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/manager/restaurants/:id/menu',
        builder: (_, state) => MenuScreen(
          restaurantId: state.pathParameters['id'],
        ),
      ),
      GoRoute(path: AppRoutes.ownerOffers, builder: (_, __) => const OwnerOffersScreen()),
      GoRoute(
        path: AppRoutes.managerCourierNew,
        builder: (_, __) => const ManagerCourierFormScreen(),
      ),
      GoRoute(
        path: '/manager/orders/:id',
        builder: (_, state) => ManagerOrderDetailScreen(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.managerHistory,
        builder: (_, __) => const ManagerOrderHistoryScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) =>
            ManagerShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.managerHome,
                builder: (_, __) => const ManagerOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.managerRestaurants,
                builder: (_, __) => const ManagerRestaurantsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.managerStores,
                builder: (_, __) => const ManagerStoresScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.managerCouriers,
                builder: (_, __) => const ManagerCouriersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.managerHelp,
                builder: (_, __) => const HelpRequestsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.managerProfile,
                builder: (_, __) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.listen(authStateProvider, (_, __) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});
