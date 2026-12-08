import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_sum.dart';
import '../../../shared/widgets/food_app_button.dart';
import '../data/restaurant_repository.dart';
import '../../orders/data/orders_repository.dart';

Future<String?> _myId(RestaurantRepository repo) async {
  final place = await repo.fetchMyRestaurant();
  return place?.id;
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class OwnerPlaceScreen extends ConsumerStatefulWidget {
  const OwnerPlaceScreen({super.key});

  @override
  ConsumerState<OwnerPlaceScreen> createState() => _OwnerPlaceScreenState();
}

class _OwnerPlaceScreenState extends ConsumerState<OwnerPlaceScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  String? _id;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final place = await ref.read(restaurantRepositoryProvider).fetchMyRestaurant();
    if (!mounted) return;
    _id = place?.id;
    _name.text = place?.name ?? '';
    _phone.text = place?.phone ?? '';
    _description.text = place?.description ?? '';
    _address.text = place?.branchAddress ?? '';
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _description.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final id = _id;
    if (id == null) return;
    try {
      await ref.read(restaurantRepositoryProvider).updatePlace(
            id: id,
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            description: _description.text.trim(),
            address: _address.text.trim(),
          );
      if (mounted) _toast(context, AppStrings.saved);
    } catch (e) {
      if (mounted) _toast(context, ApiException.formatError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.placeCard)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                TextField(controller: _name, decoration: const InputDecoration(labelText: AppStrings.placeName)),
                TextField(controller: _phone, decoration: const InputDecoration(labelText: AppStrings.phone)),
                TextField(controller: _description, decoration: const InputDecoration(labelText: AppStrings.description)),
                TextField(controller: _address, decoration: const InputDecoration(labelText: AppStrings.address)),
                const SizedBox(height: AppSpacing.lg),
                FoodAppButton(label: AppStrings.saved, onPressed: _save),
              ],
            ),
    );
  }
}

class OwnerScheduleScreen extends ConsumerStatefulWidget {
  const OwnerScheduleScreen({super.key});

  @override
  ConsumerState<OwnerScheduleScreen> createState() => _OwnerScheduleScreenState();
}

class _OwnerScheduleScreenState extends ConsumerState<OwnerScheduleScreen> {
  final _closedFrom = TextEditingController(text: '01:00');
  final _closedUntil = TextEditingController(text: '09:00');
  final _holidayDate = TextEditingController();
  final _holidayReason = TextEditingController();
  String? _id;
  bool _sundayClosed = false;
  List<Map<String, dynamic>> _holidays = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = await _myId(ref.read(restaurantRepositoryProvider));
    if (id == null || !mounted) return;
    _id = id;
    final hours = await ref.read(restaurantRepositoryProvider).fetchWorkingHours(id);
    final holidays = await ref.read(restaurantRepositoryProvider).fetchHolidays(id);
    if (!mounted) return;
    if (hours.isNotEmpty) {
      _closedFrom.text = hours.first.closedFrom;
      _closedUntil.text = hours.first.closedUntil;
      _sundayClosed = hours.any((h) => h.dayOfWeek == 0 && h.isClosed);
    }
    setState(() => _holidays = holidays);
  }

  @override
  void dispose() {
    _closedFrom.dispose();
    _closedUntil.dispose();
    _holidayDate.dispose();
    _holidayReason.dispose();
    super.dispose();
  }

  Future<void> _saveHours() async {
    final id = _id;
    if (id == null) return;
    try {
      await ref.read(restaurantRepositoryProvider).saveWeeklyHours(
            id,
            closedFrom: _closedFrom.text.trim(),
            closedUntil: _closedUntil.text.trim(),
            closedSunday: _sundayClosed,
          );
      if (mounted) _toast(context, AppStrings.saved);
    } catch (e) {
      if (mounted) _toast(context, ApiException.formatError(e));
    }
  }

  Future<void> _pause(int minutes) async {
    final id = _id;
    if (id == null) return;
    try {
      await ref.read(restaurantRepositoryProvider).setPause(id, minutes);
      if (mounted) _toast(context, AppStrings.saved);
    } catch (e) {
      if (mounted) _toast(context, ApiException.formatError(e));
    }
  }

  Future<void> _addHoliday() async {
    final id = _id;
    if (id == null || _holidayDate.text.trim().isEmpty) return;
    try {
      await ref.read(restaurantRepositoryProvider).addHoliday(
            id,
            _holidayDate.text.trim(),
            _holidayReason.text.trim(),
          );
      _holidayDate.clear();
      _holidayReason.clear();
      await _load();
    } catch (e) {
      if (mounted) _toast(context, ApiException.formatError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.schedule)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          TextField(controller: _closedFrom, decoration: const InputDecoration(labelText: AppStrings.closedFrom)),
          TextField(controller: _closedUntil, decoration: const InputDecoration(labelText: AppStrings.closedUntil)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yakshanba yopiq'),
            value: _sundayClosed,
            onChanged: (v) => setState(() => _sundayClosed = v),
          ),
          FoodAppButton(label: AppStrings.saved, onPressed: _saveHours),
          const SizedBox(height: AppSpacing.md),
          FoodAppButton(label: AppStrings.pauseHour, variant: FoodAppButtonVariant.secondary, onPressed: () => _pause(60)),
          const SizedBox(height: AppSpacing.sm),
          FoodAppButton(label: AppStrings.resumePlace, variant: FoodAppButtonVariant.secondary, onPressed: () => _pause(0)),
          const SizedBox(height: AppSpacing.lg),
          Text(AppStrings.holiday, style: AppTypography.subtitle),
          TextField(controller: _holidayDate, decoration: const InputDecoration(labelText: '2026-12-31')),
          TextField(controller: _holidayReason, decoration: const InputDecoration(labelText: AppStrings.holiday)),
          FoodAppButton(label: AppStrings.addHoliday, onPressed: _addHoliday),
          for (final holiday in _holidays)
            ListTile(
              title: Text('${holiday['date'] ?? ''}'),
              subtitle: Text('${holiday['reason'] ?? ''}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final id = _id;
                  final holidayId = holiday['id'] as String?;
                  if (id == null || holidayId == null) return;
                  await ref.read(restaurantRepositoryProvider).removeHoliday(id, holidayId);
                  await _load();
                },
              ),
            ),
        ],
      ),
    );
  }
}

class OwnerMoneyScreen extends ConsumerWidget {
  const OwnerMoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_moneyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.money)),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(ApiException.formatError(e))),
        data: (pack) {
          final finance = pack.finance;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text('${AppStrings.grossRevenue}: ${formatSum((finance['grossRevenue'] as num?) ?? 0)}'),
              Text('${AppStrings.commission}: ${formatSum((finance['platformCommission'] as num?) ?? 0)}'),
              Text('${AppStrings.netRevenue}: ${formatSum((finance['netRestaurantRevenue'] as num?) ?? 0)}'),
              const SizedBox(height: AppSpacing.lg),
              Text(AppStrings.orderHistory, style: AppTypography.subtitle),
              for (final row in pack.earnings)
                ListTile(
                  title: Text('#${row['orderNumber']}'),
                  subtitle: Text('${AppStrings.netRevenue}: ${formatSum((row['net'] as num?) ?? 0)}'),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MoneyPack {
  const _MoneyPack(this.finance, this.earnings);
  final Map<String, dynamic> finance;
  final List<Map<String, dynamic>> earnings;
}

final _moneyProvider = FutureProvider.autoDispose<_MoneyPack>((ref) async {
  final id = await _myId(ref.read(restaurantRepositoryProvider));
  if (id == null) return const _MoneyPack({}, []);
  final repo = ref.watch(restaurantRepositoryProvider);
  final finance = await repo.fetchFinance(id);
  final earnings = await repo.fetchEarnings(id);
  return _MoneyPack(finance, earnings);
});

class OwnerReviewsScreen extends ConsumerWidget {
  const OwnerReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(_reviewsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.reviews)),
      body: reviews.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(ApiException.formatError(e))),
        data: (rows) {
          if (rows.isEmpty) {
            return const Center(child: Text(AppStrings.noReviews));
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              for (final row in rows) _ReviewTile(row: row),
            ],
          );
        },
      ),
    );
  }
}

class _ReviewTile extends ConsumerStatefulWidget {
  const _ReviewTile({required this.row});
  final Map<String, dynamic> row;

  @override
  ConsumerState<_ReviewTile> createState() => _ReviewTileState();
}

class _ReviewTileState extends ConsumerState<_ReviewTile> {
  late final TextEditingController _reply = TextEditingController(text: widget.row['reply'] as String? ?? '');

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('#${row['orderNumber']} · ${row['rating']}/5', style: AppTypography.subtitle),
            if ((row['comment'] as String?)?.isNotEmpty == true) Text(row['comment'] as String),
            TextField(controller: _reply, decoration: const InputDecoration(labelText: AppStrings.reply)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  final id = await _myId(ref.read(restaurantRepositoryProvider));
                  final reviewId = row['id'] as String?;
                  if (id == null || reviewId == null) return;
                  await ref.read(restaurantRepositoryProvider).replyToReview(id, reviewId, _reply.text.trim());
                  ref.invalidate(_reviewsProvider);
                  if (context.mounted) _toast(context, AppStrings.saved);
                },
                child: const Text(AppStrings.sendReply),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _reviewsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final id = await _myId(ref.read(restaurantRepositoryProvider));
  if (id == null) return const [];
  return ref.watch(restaurantRepositoryProvider).fetchReviews(id);
});

class OwnerStaffScreen extends ConsumerStatefulWidget {
  const OwnerStaffScreen({super.key});

  @override
  ConsumerState<OwnerStaffScreen> createState() => _OwnerStaffScreenState();
}

class _OwnerStaffScreenState extends ConsumerState<OwnerStaffScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(_staffProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.staff)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: AppStrings.staffName)),
          TextField(controller: _phone, decoration: const InputDecoration(labelText: AppStrings.phone)),
          TextField(controller: _password, decoration: const InputDecoration(labelText: AppStrings.password)),
          const SizedBox(height: AppSpacing.sm),
          FoodAppButton(
            label: AppStrings.addStaff,
            onPressed: () async {
              final id = await _myId(ref.read(restaurantRepositoryProvider));
              if (id == null) return;
              try {
                await ref.read(restaurantRepositoryProvider).addStaff(
                      restaurantId: id,
                      fullName: _name.text.trim(),
                      phone: _phone.text.trim(),
                      password: _password.text,
                    );
                _name.clear();
                _phone.clear();
                _password.clear();
                ref.invalidate(_staffProvider);
              } catch (e) {
                if (context.mounted) _toast(context, ApiException.formatError(e));
              }
            },
          ),
          staff.when(
            loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Text(ApiException.formatError(e)),
            data: (rows) => Column(
              children: [
                for (final row in rows)
                  ListTile(
                    title: Text(row['fullName'] as String? ?? ''),
                    subtitle: Text(row['phone'] as String? ?? ''),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final id = await _myId(ref.read(restaurantRepositoryProvider));
                        final userId = row['userId'] as String?;
                        if (id == null || userId == null) return;
                        await ref.read(restaurantRepositoryProvider).removeStaff(id, userId);
                        ref.invalidate(_staffProvider);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final _staffProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final id = await _myId(ref.read(restaurantRepositoryProvider));
  if (id == null) return const [];
  return ref.watch(restaurantRepositoryProvider).fetchStaff(id);
});

class OwnerBranchesScreen extends ConsumerStatefulWidget {
  const OwnerBranchesScreen({super.key});

  @override
  ConsumerState<OwnerBranchesScreen> createState() => _OwnerBranchesScreenState();
}

class _OwnerBranchesScreenState extends ConsumerState<OwnerBranchesScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(_branchesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.branches)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: AppStrings.branchName)),
          TextField(controller: _address, decoration: const InputDecoration(labelText: AppStrings.address)),
          const SizedBox(height: AppSpacing.sm),
          FoodAppButton(
            label: AppStrings.addBranch,
            onPressed: () async {
              final id = await _myId(ref.read(restaurantRepositoryProvider));
              if (id == null) return;
              try {
                await ref.read(restaurantRepositoryProvider).addBranch(
                      restaurantId: id,
                      name: _name.text.trim(),
                      address: _address.text.trim(),
                    );
                _name.clear();
                _address.clear();
                ref.invalidate(_branchesProvider);
              } catch (e) {
                if (context.mounted) _toast(context, ApiException.formatError(e));
              }
            },
          ),
          branches.when(
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Text(ApiException.formatError(e)),
            data: (rows) => Column(
              children: [
                for (final row in rows)
                  ListTile(
                    title: Text(row['name'] as String? ?? ''),
                    subtitle: Text(row['address'] as String? ?? ''),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final _branchesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final id = await _myId(ref.read(restaurantRepositoryProvider));
  if (id == null) return const [];
  return ref.watch(restaurantRepositoryProvider).fetchBranches(id);
});

class OwnerOffersScreen extends ConsumerWidget {
  const OwnerOffersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offers = ref.watch(_offersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.sharedCatalog)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          FoodAppButton(
            label: AppStrings.enrollCatalog,
            onPressed: () async {
              final id = await _myId(ref.read(restaurantRepositoryProvider));
              if (id == null) return;
              try {
                await ref.read(restaurantRepositoryProvider).enrollCatalog(id);
                ref.invalidate(_offersProvider);
                if (context.mounted) _toast(context, AppStrings.saved);
              } catch (e) {
                if (context.mounted) _toast(context, ApiException.formatError(e));
              }
            },
          ),
          offers.when(
            loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Text(ApiException.formatError(e)),
            data: (rows) {
              if (rows.isEmpty) return const Padding(padding: EdgeInsets.all(24), child: Text(AppStrings.noOffers));
              return Column(
                children: [
                  for (final row in rows) _OfferTile(row: row),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OfferTile extends ConsumerStatefulWidget {
  const _OfferTile({required this.row});
  final Map<String, dynamic> row;

  @override
  ConsumerState<_OfferTile> createState() => _OfferTileState();
}

class _OfferTileState extends ConsumerState<_OfferTile> {
  late final TextEditingController _price = TextEditingController(text: '${widget.row['price'] ?? ''}');

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.row['product'] as Map<String, dynamic>?;
    final name = product?['name'] as String? ?? '';
    final listed = widget.row['isListed'] == true && widget.row['isAvailable'] != false;
    return ListTile(
      title: Text(name),
      subtitle: TextField(
        controller: _price,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: AppStrings.editPrice),
        onSubmitted: (value) async {
          final id = widget.row['id'] as String?;
          final price = num.tryParse(value);
          if (id == null || price == null) return;
          await ref.read(restaurantRepositoryProvider).updateOffer(id, price: price);
        },
      ),
      trailing: Switch(
        value: listed,
        onChanged: (value) async {
          final id = widget.row['id'] as String?;
          if (id == null) return;
          await ref.read(restaurantRepositoryProvider).updateOffer(id, isAvailable: value, isListed: value);
          ref.invalidate(_offersProvider);
        },
      ),
    );
  }
}

final _offersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final id = await _myId(ref.read(restaurantRepositoryProvider));
  if (id == null) return const [];
  return ref.watch(restaurantRepositoryProvider).fetchOffers(id);
});

class KitchenReceiptScreen extends ConsumerWidget {
  const KitchenReceiptScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(_receiptProvider(orderId));
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.kitchenReceipt)),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(ApiException.formatError(e))),
        data: (row) {
          final lines = row.items.map((item) => '${item.quantity} x ${item.name}').join('\n');
          final text = '#${row.orderNumber}\n$lines\n${AppStrings.orderTotal}: ${formatSum(row.total)}';
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text('№${row.orderNumber}', style: AppTypography.kitchen),
              const SizedBox(height: 16),
              Text(lines, style: AppTypography.title),
              const SizedBox(height: 16),
              Text('${AppStrings.orderTotal}: ${formatSum(row.total)}', style: AppTypography.title),
              const SizedBox(height: AppSpacing.lg),
              FoodAppButton(
                label: 'Nusxa olish',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: text));
                  _toast(context, AppStrings.saved);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

final _receiptProvider = FutureProvider.autoDispose.family((ref, String orderId) {
  return ref.watch(ordersRepositoryProvider).fetchOrder(orderId);
});
