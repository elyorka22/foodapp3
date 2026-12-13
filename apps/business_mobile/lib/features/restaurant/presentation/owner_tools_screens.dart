import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_sum.dart';
import '../../../core/utils/image_url.dart';
import '../../../shared/widgets/food_app_button.dart';
import '../../menu/data/upload_repository.dart';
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
  final _picker = ImagePicker();
  String? _id;
  String? _logoUrl;
  String? _coverUrl;
  String? _logoFile;
  String? _coverFile;
  bool _loading = true;
  bool _saving = false;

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
    _logoUrl = place?.logoUrl;
    _coverUrl = place?.coverUrl;
    setState(() => _loading = false);
  }

  Future<void> _pickLogo() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (file == null || !mounted) return;
    setState(() => _logoFile = file.path);
  }

  Future<void> _pickCover() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null || !mounted) return;
    setState(() => _coverFile = file.path);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final id = _id;
    if (id == null || _saving) return;
    setState(() => _saving = true);
    try {
      var logoUrl = _logoUrl;
      var coverUrl = _coverUrl;
      final uploads = ref.read(uploadRepositoryProvider);
      final logoFile = _logoFile;
      if (logoFile != null) {
        logoUrl = await uploads.uploadImage(logoFile);
      }
      final coverFile = _coverFile;
      if (coverFile != null) {
        coverUrl = await uploads.uploadImage(coverFile);
      }
      await ref.read(restaurantRepositoryProvider).updatePlace(
            id: id,
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            description: _description.text.trim(),
            logoUrl: logoUrl,
            coverUrl: coverUrl,
          );
      if (!mounted) return;
      setState(() {
        _logoUrl = logoUrl;
        _coverUrl = coverUrl;
        _logoFile = null;
        _coverFile = null;
      });
      _toast(context, AppStrings.saved);
    } catch (e) {
      if (mounted) _toast(context, ApiException.formatError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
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
                const SizedBox(height: AppSpacing.md),
                TextField(controller: _phone, decoration: const InputDecoration(labelText: AppStrings.phone)),
                const SizedBox(height: AppSpacing.md),
                TextField(controller: _description, decoration: const InputDecoration(labelText: AppStrings.description)),
                const SizedBox(height: AppSpacing.lg),
                Text(AppStrings.logo, style: AppTypography.subtitle),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _PlaceImageTile(
                    imageUrl: _logoUrl,
                    localPath: _logoFile,
                    width: 96,
                    height: 96,
                    radius: 48,
                    onPick: _saving ? null : _pickLogo,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(AppStrings.homeBanner, style: AppTypography.subtitle),
                const SizedBox(height: 4),
                Text(AppStrings.homeBannerHint, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.sm),
                _PlaceImageTile(
                  imageUrl: _coverUrl,
                  localPath: _coverFile,
                  width: double.infinity,
                  height: 160,
                  radius: 16,
                  onPick: _saving ? null : _pickCover,
                ),
                const SizedBox(height: AppSpacing.lg),
                FoodAppButton(
                  label: AppStrings.save,
                  isLoading: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
    );
  }
}

class _PlaceImageTile extends StatelessWidget {
  const _PlaceImageTile({
    required this.imageUrl,
    required this.localPath,
    required this.width,
    required this.height,
    required this.radius,
    required this.onPick,
  });

  final String? imageUrl;
  final String? localPath;
  final double width;
  final double height;
  final double radius;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final resolved = localPath ?? resolveImageUrl(imageUrl);
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: resolved == null
            ? const Center(child: Icon(Icons.add_photo_alternate_outlined, size: 32))
            : localPath != null
                ? Image.file(File(localPath!), fit: BoxFit.cover, width: width, height: height)
                : CachedNetworkImage(
                    imageUrl: resolved,
                    fit: BoxFit.cover,
                    width: width,
                    height: height,
                  ),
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
  bool? _isOpen;
  DateTime? _pausedUntil;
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
    PlaceOpenState? openState;
    try {
      openState = await ref.read(restaurantRepositoryProvider).fetchAvailability(id);
    } catch (_) {
      openState = null;
    }
    if (!mounted) return;
    setState(() {
      _holidays = holidays;
      if (openState != null) {
        _isOpen = openState.isOpen;
        _pausedUntil = openState.pausedUntil;
      }
    });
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
      final until = await ref.read(restaurantRepositoryProvider).setPause(id, minutes);
      final openState = await ref.read(restaurantRepositoryProvider).fetchAvailability(id);
      if (!mounted) return;
      setState(() {
        _isOpen = minutes > 0 ? false : openState.isOpen;
        _pausedUntil = openState.pausedUntil ?? until;
      });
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
          _PlaceOpenBanner(isOpen: _isOpen, pausedUntil: _pausedUntil),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _closedFrom, decoration: const InputDecoration(labelText: AppStrings.closedFrom)),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _closedUntil, decoration: const InputDecoration(labelText: AppStrings.closedUntil)),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yakshanba yopiq'),
            value: _sundayClosed,
            onChanged: (v) => setState(() => _sundayClosed = v),
          ),
          const SizedBox(height: AppSpacing.sm),
          FoodAppButton(label: AppStrings.saved, onPressed: _saveHours),
          const SizedBox(height: AppSpacing.md),
          FoodAppButton(label: AppStrings.pauseHour, variant: FoodAppButtonVariant.secondary, onPressed: () => _pause(60)),
          const SizedBox(height: AppSpacing.md),
          FoodAppButton(label: AppStrings.resumePlace, variant: FoodAppButtonVariant.secondary, onPressed: () => _pause(0)),
          const SizedBox(height: AppSpacing.lg),
          Text(AppStrings.holiday, style: AppTypography.subtitle),
          const SizedBox(height: AppSpacing.sm),
          TextField(controller: _holidayDate, decoration: const InputDecoration(labelText: '2026-12-31')),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _holidayReason, decoration: const InputDecoration(labelText: AppStrings.holiday)),
          const SizedBox(height: AppSpacing.md),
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

class _PlaceOpenBanner extends StatelessWidget {
  const _PlaceOpenBanner({required this.isOpen, required this.pausedUntil});

  final bool? isOpen;
  final DateTime? pausedUntil;

  @override
  Widget build(BuildContext context) {
    if (isOpen == null) return const SizedBox.shrink();

    final until = pausedUntil?.toLocal();
    final stillPaused = !isOpen! && until != null && until.isAfter(DateTime.now());
    final label = isOpen!
        ? AppStrings.placeOpen
        : stillPaused
            ? AppStrings.placeClosedUntil(_clock(until))
            : AppStrings.placeClosed;
    final color = isOpen! ? AppColors.green : AppColors.danger;
    final tint = isOpen! ? AppColors.greenTint : AppColors.dangerTint;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            isOpen! ? Icons.storefront_outlined : Icons.store_mall_directory_outlined,
            color: color,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: AppTypography.title.copyWith(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

String _clock(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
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
              const SizedBox(height: AppSpacing.sm),
              Text('${AppStrings.commission}: ${formatSum((finance['platformCommission'] as num?) ?? 0)}'),
              const SizedBox(height: AppSpacing.sm),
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
            if ((row['comment'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(row['comment'] as String),
            ],
            const SizedBox(height: AppSpacing.md),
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
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _phone, decoration: const InputDecoration(labelText: AppStrings.phone)),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _password, decoration: const InputDecoration(labelText: AppStrings.password)),
          const SizedBox(height: AppSpacing.lg),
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
