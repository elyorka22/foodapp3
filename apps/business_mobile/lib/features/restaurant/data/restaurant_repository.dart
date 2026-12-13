import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_parse.dart';
import '../../../core/utils/owner_login.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../../shared/models/working_hour_model.dart';

final restaurantRepositoryProvider = Provider<RestaurantRepository>((ref) {
  return RestaurantRepository(ref.watch(dioProvider));
});

class RestaurantRepository {
  RestaurantRepository(this._dio);

  final Dio _dio;

  Future<RestaurantModel?> fetchMyRestaurant() async {
    final res = await _dio.get<dynamic>(ApiPaths.restaurantsAdmin);
    final list = parseListResponse(res.data);
    if (list.isEmpty) return null;
    return RestaurantModel.fromJson(list.first);
  }

  Future<List<RestaurantModel>> fetchAllRestaurants({String? vertical}) async {
    final res = await _dio.get<dynamic>(
      ApiPaths.restaurantsAdmin,
      queryParameters: {
        'limit': 100,
        if (vertical != null) 'vertical': vertical,
      },
    );
    return parseListResponse(res.data).map(RestaurantModel.fromJson).toList();
  }

  Future<RestaurantModel> fetchRestaurant(String id) async {
    final res = await _dio.get<Map<String, dynamic>>(ApiPaths.restaurant(id));
    return RestaurantModel.fromJson(res.data!);
  }

  Future<RestaurantModel> createRestaurant(RestaurantModel restaurant) async {
    final res = await _dio.post<Map<String, dynamic>>(
      ApiPaths.restaurants,
      data: restaurant.toCreateJson(),
    );
    return RestaurantModel.fromJson(res.data!);
  }

  Future<RestaurantModel> updateRestaurant(RestaurantModel restaurant) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      ApiPaths.restaurant(restaurant.id),
      data: restaurant.toUpdateJson(),
    );
    return RestaurantModel.fromJson(res.data!);
  }

  /// Create or update business panel owner without PATCH ownerLogin/ownerFullName
  /// (compatible with older API that only accepts ownerPassword on PATCH).
  Future<void> syncOwnerAccount({
    required String restaurantId,
    required String login,
    required String password,
    String? fullName,
  }) async {
    try {
      await _dio.post(
        ApiPaths.restaurantOwnerAccount(restaurantId),
        data: {
          'login': login,
          'password': password,
          if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
        },
      );
      return;
    } on DioException catch (e) {
      if (e.response?.statusCode != 404 && e.response?.statusCode != 405) {
        rethrow;
      }
    }

    await _createOwnerViaUsers(
      restaurantId: restaurantId,
      login: login,
      password: password,
      fullName: fullName,
    );
  }

  /// Password reset only — works on older API (ownerPassword on PATCH).
  Future<void> resetOwnerPassword(String restaurantId, String password) async {
    await _dio.patch(
      ApiPaths.restaurant(restaurantId),
      data: {'ownerPassword': password},
    );
  }

  Future<void> _createOwnerViaUsers({
    required String restaurantId,
    required String login,
    required String password,
    String? fullName,
  }) async {
    final parts = parseOwnerLogin(login);
    await _dio.post(
      ApiPaths.users,
      data: {
        'email': parts.email,
        if (parts.phone != null) 'phone': parts.phone,
        'password': password,
        'role': 'BUSINESS',
        'restaurantId': restaurantId,
        if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
      },
    );
  }

  Future<RestaurantStatsModel> fetchStats(String restaurantId) async {
    final res = await _dio.get<Map<String, dynamic>>(ApiPaths.restaurantStats(restaurantId));
    return RestaurantStatsModel.fromJson(res.data!);
  }

  Future<void> updatePlace({
    required String id,
    required String name,
    String? phone,
    String? description,
    String? logoUrl,
    String? coverUrl,
  }) async {
    await _dio.patch(ApiPaths.restaurant(id), data: {
      'name': name,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (description != null) 'description': description,
      if (logoUrl != null && logoUrl.isNotEmpty) 'logoUrl': logoUrl,
      if (coverUrl != null && coverUrl.isNotEmpty) 'coverUrl': coverUrl,
    });
  }

  Future<void> saveWeeklyHours(
    String restaurantId, {
    required String closedFrom,
    required String closedUntil,
    required bool closedSunday,
  }) async {
    final hours = buildWeeklyHours(
      closedFrom: closedFrom,
      closedUntil: closedUntil,
      closedSunday: closedSunday,
    );
    await _dio.post(
      ApiPaths.restaurantWorkingHours(restaurantId),
      data: {'hours': hours.map((h) => h.toJson()).toList()},
    );
  }

  Future<List<Map<String, dynamic>>> fetchHolidays(String restaurantId) async {
    final res = await _dio.get<dynamic>(ApiPaths.restaurantHolidays(restaurantId));
    return parseListResponse(res.data);
  }

  Future<void> addHoliday(String restaurantId, String date, String reason) async {
    await _dio.post(ApiPaths.restaurantHolidays(restaurantId), data: {
      'date': date,
      if (reason.isNotEmpty) 'reason': reason,
    });
  }

  Future<void> removeHoliday(String restaurantId, String holidayId) async {
    await _dio.delete(ApiPaths.restaurantHoliday(restaurantId, holidayId));
  }

  Future<DateTime?> setPause(String restaurantId, int minutes) async {
    final res = await _dio.post<Map<String, dynamic>>(
      ApiPaths.restaurantPause(restaurantId),
      data: {'minutes': minutes},
    );
    return _readPausedUntil(res.data?['pausedUntil']);
  }

  /// Open or closed right now, including a one-hour pause.
  Future<PlaceOpenState> fetchAvailability(String restaurantId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      ApiPaths.restaurantAvailability(restaurantId),
    );
    final data = res.data ?? {};
    return PlaceOpenState(
      isOpen: data['isOpen'] == true,
      pausedUntil: _readPausedUntil(data['pausedUntil']),
    );
  }

  Future<Map<String, dynamic>> fetchFinance(String restaurantId) async {
    final res = await _dio.get<Map<String, dynamic>>(ApiPaths.restaurantFinance(restaurantId));
    return res.data ?? {};
  }

  Future<List<Map<String, dynamic>>> fetchEarnings(String restaurantId) async {
    final res = await _dio.get<dynamic>(ApiPaths.restaurantEarnings(restaurantId));
    return parseListResponse(res.data);
  }

  Future<List<Map<String, dynamic>>> fetchStaff(String restaurantId) async {
    final res = await _dio.get<dynamic>(ApiPaths.restaurantStaff(restaurantId));
    return parseListResponse(res.data);
  }

  Future<void> addStaff({
    required String restaurantId,
    required String fullName,
    required String phone,
    required String password,
  }) async {
    await _dio.post(ApiPaths.restaurantStaff(restaurantId), data: {
      'fullName': fullName,
      'phone': phone,
      'password': password,
    });
  }

  Future<void> removeStaff(String restaurantId, String userId) async {
    await _dio.delete(ApiPaths.restaurantStaffUser(restaurantId, userId));
  }

  Future<List<Map<String, dynamic>>> fetchReviews(String restaurantId) async {
    final res = await _dio.get<dynamic>(ApiPaths.restaurantReviews(restaurantId));
    return parseListResponse(res.data);
  }

  Future<void> replyToReview(String restaurantId, String reviewId, String reply) async {
    await _dio.post(
      ApiPaths.restaurantReviewReply(restaurantId, reviewId),
      data: {'reply': reply},
    );
  }

  Future<void> enrollCatalog(String restaurantId) async {
    await _dio.post(ApiPaths.enrollCatalog, data: {'businessId': restaurantId});
  }

  Future<List<Map<String, dynamic>>> fetchOffers(String restaurantId) async {
    final res = await _dio.get<dynamic>(
      ApiPaths.productOffers,
      queryParameters: {'businessId': restaurantId},
    );
    return parseListResponse(res.data);
  }

  Future<void> updateOffer(String offerId, {num? price, bool? isAvailable, bool? isListed}) async {
    await _dio.patch(ApiPaths.productOffer(offerId), data: {
      if (price != null) 'price': price,
      if (isAvailable != null) 'isAvailable': isAvailable,
      if (isListed != null) 'isListed': isListed,
    });
  }

  Future<List<WorkingHourModel>> fetchWorkingHours(String restaurantId) async {
    final res = await _dio.get<List<dynamic>>(ApiPaths.restaurantWorkingHours(restaurantId));
    return (res.data ?? [])
        .whereType<Map<String, dynamic>>()
        .map(WorkingHourModel.fromJson)
        .toList();
  }
}

class PlaceOpenState {
  const PlaceOpenState({required this.isOpen, this.pausedUntil});

  final bool isOpen;
  final DateTime? pausedUntil;
}

DateTime? _readPausedUntil(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}
