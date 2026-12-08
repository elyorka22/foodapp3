import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_uz.dart';
import '../../../shared/widgets/action_feedback.dart';
import '../../../shared/widgets/async_page_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/control_list_card.dart';
import '../../../shared/widgets/detail_sheet.dart';
import '../../../shared/widgets/header_action.dart';
import '../../../shared/widgets/image_framing_controls.dart';
import '../../../shared/widgets/image_upload_field.dart';
import '../../../shared/widgets/mutation_button.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/section_panel.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../settings/data/settings_model.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../businesses/data/businesses_repository.dart';
import '../../businesses/data/restaurant_model.dart';
import '../../cities/data/cities_repository.dart';
import '../../shell/control_vertical_scope.dart';
import '../data/banner_model.dart';
import '../data/banner_placement.dart';
import '../data/promo_model.dart';
import '../data/promotions_repository.dart';

final _bannerBusinessesProvider =
    FutureProvider.autoDispose<List<ControlRestaurant>>((ref) async {
  final page = await ref.watch(businessesRepositoryProvider).fetchRestaurants(
        page: 1,
        limit: 100,
      );
  return page.data;
});

final _bannerCitiesProvider =
    FutureProvider.autoDispose<List<ControlCity>>((ref) {
  return ref.watch(citiesRepositoryProvider).fetchCities();
});

final _bannerCityFilterProvider = StateProvider<String?>((ref) => null);

final _cityBusinessesProvider = FutureProvider.autoDispose
    .family<List<ControlRestaurant>, String>((ref, cityId) async {
  final page = await ref.watch(businessesRepositoryProvider).fetchRestaurants(
        page: 1,
        limit: 200,
        query: {'cityId': cityId},
      );
  return page.data;
});

String _promoSummary(ControlPromoCode promo) {
  final percent = promo.type.toUpperCase().contains('PERCENT');
  final parts = <String>[
    percent ? '${promo.value}% chegirma' : '${formatMoney(promo.value)} chegirma',
    promo.oncePerCustomer
        ? 'har bir odamga bir marta'
        : 'bir odam qayta ishlata oladi',
  ];
  final minOrder = promo.minimumOrderAmount;
  if (minOrder != null && minOrder > 0) {
    parts.add('${formatMoney(minOrder)} dan');
  }
  if (promo.usageLimit != null) {
    parts.add('${promo.usageCount}/${promo.usageLimit} marta');
  }
  if (promo.expiresAt != null) {
    parts.add('${formatDateTime(promo.expiresAt)} gacha');
  }
  return parts.join(' · ');
}

String _businessPath(ControlRestaurant business) {
  final slug = business.slug.trim().isEmpty ? business.id : business.slug;
  if (business.businessTypeMenuMode == 'GLOBAL_DISH') {
    return '/restaurants/$slug';
  }
  return '/shops/$slug';
}

class _PromotionsBundle {
  const _PromotionsBundle({
    required this.banners,
    required this.promos,
  });

  final List<ControlBanner> banners;
  final List<ControlPromoCode> promos;
}

final promotionsProvider =
    FutureProvider.autoDispose<_PromotionsBundle>((ref) async {
  final repo = ref.watch(promotionsRepositoryProvider);
  final banners = await repo.fetchBannersAdmin();
  final promos = await repo.fetchPromoCodes();
  return _PromotionsBundle(banners: banners, promos: promos);
});

class PromotionsScreen extends ConsumerWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(promotionsProvider);
    final showBanners = ref.watch(controlNavEntryIdProvider) != 'promotions';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: showBanners ? AppStrings.navBanners : AppStrings.navPromotions,
          trailing: showBanners
              ? HeaderAction(
                  label: AppStrings.addBanner,
                  icon: Icons.add_photo_alternate_outlined,
                  onPressed: () => showDetailSheet(
                    context: context,
                    title: AppStrings.addBanner,
                    initialChildSize: 0.92,
                    builder: (_) => _BannerFormSheet(
                      initialCityId: ref.read(_bannerCityFilterProvider),
                    ),
                  ),
                )
              : null,
        ),
        Expanded(
          child: AsyncPageBody<_PromotionsBundle>(
            asyncValue: async,
            onRefresh: () => ref.refresh(promotionsProvider.future),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            dataBuilder: (bundle) {
              if (showBanners) {
                return _BannersBody(banners: bundle.banners);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Avtomatik chegirma o‘zi qo‘llanadi. Promo kodni mijoz buyurtmada kiritadi. Ikkalasi birga qo‘shilmaydi.',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  const _AutoOffersCard(),
                  const SizedBox(height: 16),
                  SectionPanel(
                    title: AppStrings.promosSection,
                    subtitle:
                        'Mijoz kodni o‘zi yozadi. Kod ishlasa, avtomatik chegirma o‘chadi.',
                    trailing: HeaderAction(
                      label: AppStrings.create,
                      onPressed: () => showDetailSheet(
                        context: context,
                        title: AppStrings.addPromo,
                        builder: (_) => const _PromoFormSheet(),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (bundle.promos.isEmpty)
                          Text(
                            'Hali promo kod yo‘q. «Yaratish» bilan qo‘shiladi.',
                            style: AppTypography.bodySmall,
                          )
                        else
                          ...bundle.promos.map((p) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ControlListCard(
                                title: p.code,
                                subtitle: _promoSummary(p),
                                trailing: StatusChip(
                                  status: p.isActive
                                      ? 'DELIVERED'
                                      : 'CANCELLED',
                                  label: p.isActive
                                      ? AppStrings.active
                                      : AppStrings.inactive,
                                ),
                                onTap: () => showDetailSheet(
                                  context: context,
                                  title: AppStrings.details,
                                  builder: (_) => _PromoFormSheet(promo: p),
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BannersBody extends ConsumerWidget {
  const _BannersBody({required this.banners});

  final List<ControlBanner> banners;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businesses =
        ref.watch(_bannerBusinessesProvider).valueOrNull ?? const [];
    final cities = ref.watch(_bannerCitiesProvider).valueOrNull ?? const [];
    final storedCity = ref.watch(_bannerCityFilterProvider);
    final selectedCityId = storedCity ??
        (cities.isEmpty
            ? null
            : cities
                .firstWhere((c) => c.isDefault, orElse: () => cities.first)
                .id);
    final visible = selectedCityId == null
        ? banners
        : banners.where((b) => b.cityId == selectedCityId).toList();
    final names = <String, String>{
      for (final b in businesses) b.id: b.name,
    };

    final home = visible
        .where(
          (b) =>
              (b.businessId ?? '').trim().isEmpty &&
              b.placement.toUpperCase() != BannerPlacement.dishPicks,
        )
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final picks = visible
        .where(
          (b) =>
              (b.businessId ?? '').trim().isEmpty &&
              b.placement.toUpperCase() == BannerPlacement.dishPicks,
        )
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final menuIds = <String>[];
    final menu = <String, List<ControlBanner>>{};
    for (final banner in visible) {
      final id = banner.businessId?.trim() ?? '';
      if (id.isEmpty) continue;
      menu.putIfAbsent(id, () {
        menuIds.add(id);
        return [];
      }).add(banner);
    }
    for (final list in menu.values) {
      list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cities.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            value: cities.any((c) => c.id == selectedCityId)
                ? selectedCityId
                : null,
            decoration: const InputDecoration(labelText: AppStrings.businessCity),
            items: [
              for (final city in cities)
                DropdownMenuItem(value: city.id, child: Text(city.name)),
            ],
            onChanged: (value) {
              ref.read(_bannerCityFilterProvider.notifier).state = value;
            },
          ),
          const SizedBox(height: 12),
        ],
        _BannerGroup(
          title: AppStrings.bannerPageHome,
          subtitle: home.isEmpty
              ? AppStrings.bannerEmptyHint
              : AppStrings.bannersHomeHint,
          banners: home,
        ),
        const SizedBox(height: 16),
        _BannerGroup(
          title: AppStrings.bannerPagePicks,
          subtitle: picks.isEmpty
              ? AppStrings.bannerEmptyHint
              : AppStrings.bannersPicksHint,
          banners: picks,
        ),
        for (final id in menuIds) ...[
          const SizedBox(height: 16),
          _BannerGroup(
            title: '${AppStrings.bannerPageMenu} · ${names[id] ?? id}',
            subtitle: AppStrings.bannersMenuHint,
            banners: menu[id]!,
          ),
        ],
      ],
    );
  }
}

class _BannerGroup extends ConsumerWidget {
  const _BannerGroup({
    required this.title,
    required this.subtitle,
    required this.banners,
  });

  final String title;
  final String subtitle;
  final List<ControlBanner> banners;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SectionPanel(
      title: title,
      subtitle: subtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (banners.isEmpty)
            Text(AppStrings.emptyList, style: AppTypography.bodySmall)
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: banners.length,
              onReorder: (oldIndex, newIndex) async {
                if (newIndex > oldIndex) newIndex -= 1;
                final next = [...banners];
                final item = next.removeAt(oldIndex);
                next.insert(newIndex, item);
                try {
                  await ref.read(promotionsRepositoryProvider).reorderBanners(
                        next.map((e) => e.id).toList(),
                      );
                  ref.invalidate(promotionsProvider);
                } catch (e) {
                  if (context.mounted) showActionError(context, e);
                }
              },
              itemBuilder: (context, index) {
                final b = banners[index];
                return Padding(
                  key: ValueKey(b.id),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ControlListCard(
                    leading: _BannerThumb(banner: b),
                    title: b.title.isNotEmpty ? b.title : title,
                    subtitle: (b.linkUrl ?? '').trim().isEmpty
                        ? null
                        : b.linkUrl,
                    trailing: StatusChip(
                      status: b.isActive ? 'DELIVERED' : 'CANCELLED',
                      label: b.isActive
                          ? AppStrings.active
                          : AppStrings.inactive,
                    ),
                    onTap: () => showDetailSheet(
                      context: context,
                      title: AppStrings.details,
                      initialChildSize: 0.92,
                      builder: (_) => _BannerFormSheet(banner: b),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _CityBusinessSheet extends ConsumerWidget {
  const _CityBusinessSheet({required this.cityId});

  final String cityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_cityBusinessesProvider(cityId));
    return SafeArea(
      child: async.when(
        loading: () => const SizedBox(
          height: 180,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => const Padding(
          padding: EdgeInsets.all(24),
          child: Text(AppStrings.requestFailed),
        ),
        data: (list) => ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text(AppStrings.bannerLinkHint),
            ),
            ListTile(
              title: const Text(AppStrings.bannerNoLink),
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final business in list)
              ListTile(
                title: Text(business.name),
                subtitle: Text(business.businessTypeName ?? ''),
                onTap: () => Navigator.pop(context, business.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _LinkPickerField extends ConsumerWidget {
  const _LinkPickerField({
    required this.cityId,
    required this.businessId,
    required this.linkText,
    required this.enabled,
    required this.onPick,
  });

  final String? cityId;
  final String? businessId;
  final String linkText;
  final bool enabled;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = (cityId ?? '').trim();
    final businesses = city.isEmpty
        ? const <ControlRestaurant>[]
        : ref.watch(_cityBusinessesProvider(city)).valueOrNull ?? const [];
    var label = AppStrings.bannerNoLink;
    if ((businessId ?? '').isNotEmpty) {
      for (final business in businesses) {
        if (business.id == businessId) label = business.name;
      }
    } else {
      for (final business in businesses) {
        if (_businessPath(business) == linkText.trim()) label = business.name;
      }
      if (label == AppStrings.bannerNoLink && linkText.trim().isNotEmpty) {
        label = linkText.trim();
      }
    }
    return InkWell(
      onTap: enabled ? onPick : null,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: AppStrings.bannerLink,
          hintText: AppStrings.bannerLinkHint,
        ),
        child: Text(label),
      ),
    );
  }
}

class _BusinessPicker extends ConsumerWidget {
  const _BusinessPicker({
    required this.businessId,
    required this.enabled,
    required this.onChanged,
  });

  final String? businessId;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businesses =
        ref.watch(_bannerBusinessesProvider).valueOrNull ?? const [];
    final ids = businesses.map((b) => b.id).toSet();
    final selected = ids.contains(businessId) ? businessId : null;
    return DropdownButtonFormField<String>(
      value: selected,
      decoration: const InputDecoration(
        labelText: AppStrings.bannerPickBusiness,
      ),
      items: [
        for (final b in businesses)
          DropdownMenuItem(value: b.id, child: Text(b.name)),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}

class _BannerThumb extends StatelessWidget {
  const _BannerThumb({required this.banner});

  final ControlBanner banner;

  @override
  Widget build(BuildContext context) {
    final url = banner.imageUrl.trim();
    final framing = banner.framing;
    final onMenu = (banner.businessId ?? '').trim().isNotEmpty;
    final width = 96.0;
    final height = onMenu ? 34.0 : width * 2 / 7;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: width,
        height: height,
        child: url.isEmpty
            ? const ColoredBox(
                color: Color(0xFFE4E4E7),
                child: Icon(Icons.image_outlined, size: 20),
              )
            : ProductionFramedImage(
                url: url,
                scale: framing.imageScale,
                x: framing.imagePositionX,
                y: framing.imagePositionY,
                mode: ProductionFrameMode.cover,
              ),
      ),
    );
  }
}

class _AutoOffersCard extends ConsumerStatefulWidget {
  const _AutoOffersCard();

  @override
  ConsumerState<_AutoOffersCard> createState() => _AutoOffersCardState();
}

class _AutoOffersCardState extends ConsumerState<_AutoOffersCard> {
  final _freeFrom = TextEditingController();
  final _firstValue = TextEditingController();
  final _happyPercent = TextEditingController();
  final _happyStart = TextEditingController();
  final _happyEnd = TextEditingController();
  bool _firstOn = false;
  String _firstType = 'PERCENTAGE';
  bool _happyOn = false;
  bool _ready = false;
  bool _busy = false;

  @override
  void dispose() {
    _freeFrom.dispose();
    _firstValue.dispose();
    _happyPercent.dispose();
    _happyStart.dispose();
    _happyEnd.dispose();
    super.dispose();
  }

  void _fill(AdminSettings settings) {
    _freeFrom.text = settings.freeDeliveryThreshold.toString();
    _firstValue.text = settings.firstOrderValue.toString();
    _happyPercent.text = settings.happyHourPercent.toString();
    _happyStart.text = settings.happyHourStart;
    _happyEnd.text = settings.happyHourEnd;
    _firstOn = settings.firstOrderEnabled;
    _firstType = settings.firstOrderType;
    _happyOn = settings.happyHourEnabled;
    _ready = true;
  }

  Future<void> _save(AdminSettings current) async {
    setState(() => _busy = true);
    try {
      final updated = current.copyWith(
        freeDeliveryThreshold: num.tryParse(_freeFrom.text.trim()) ?? 0,
        firstOrderEnabled: _firstOn,
        firstOrderType: _firstType,
        firstOrderValue: num.tryParse(_firstValue.text.trim()) ?? 0,
        happyHourEnabled: _happyOn,
        happyHourPercent: num.tryParse(_happyPercent.text.trim()) ?? 0,
        happyHourStart: _happyStart.text.trim().isEmpty ? '14:00' : _happyStart.text.trim(),
        happyHourEnd: _happyEnd.text.trim().isEmpty ? '17:00' : _happyEnd.text.trim(),
      );
      await ref.read(settingsRepositoryProvider).updateAdminSettings(
            updated,
            includeHomeServiceCards: false,
          );
      ref.invalidate(settingsProvider);
      if (mounted) showActionSnackBar(context, AppStrings.saved);
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(settingsProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (settings) {
        if (!_ready) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _fill(settings));
          });
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionPanel(
              title: 'Bepul yetkazish',
              subtitle:
                  'Buyurtma shu summadan katta bo‘lsa, yetkazish 0 so‘m. 0 — o‘chiq.',
              child: TextField(
                controller: _freeFrom,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Summa, so‘m',
                  hintText: 'Masalan 100000',
                ),
              ),
            ),
            const SizedBox(height: 12),
            SectionPanel(
              title: 'Birinchi buyurtma',
              subtitle:
                  'Shu telefon raqamidan birinchi marta buyurtma qilganda.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Yoqilgan'),
                    value: _firstOn,
                    onChanged: _busy ? null : (v) => setState(() => _firstOn = v),
                  ),
                  if (_firstOn) ...[
                    DropdownButtonFormField<String>(
                      value: _firstType,
                      decoration: const InputDecoration(labelText: 'Chegirma turi'),
                      items: const [
                        DropdownMenuItem(value: 'PERCENTAGE', child: Text('Foiz')),
                        DropdownMenuItem(value: 'FIXED', child: Text('So‘m')),
                      ],
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _firstType = v ?? _firstType),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _firstValue,
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _firstType == 'FIXED' ? 'Summa, so‘m' : 'Foiz',
                        hintText: _firstType == 'FIXED' ? 'Masalan 10000' : 'Masalan 10',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionPanel(
              title: 'Baxtli soat',
              subtitle: 'Har kuni shu soatlarda, Toshkent vaqti bilan.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Yoqilgan'),
                    value: _happyOn,
                    onChanged: _busy ? null : (v) => setState(() => _happyOn = v),
                  ),
                  if (_happyOn) ...[
                    TextField(
                      controller: _happyPercent,
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Chegirma, %',
                        hintText: 'Masalan 15',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _happyStart,
                      enabled: !_busy,
                      decoration: const InputDecoration(
                        labelText: 'Boshlanish',
                        hintText: '14:00',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _happyEnd,
                      enabled: !_busy,
                      decoration: const InputDecoration(
                        labelText: 'Tugash',
                        hintText: '17:00',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Saqlash uchta avtomatik chegirmani birga yangilaydi.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 8),
            MutationButton(
              label: AppStrings.save,
              loading: _busy,
              onPressed: () => _save(settings),
            ),
          ],
        );
      },
    );
  }
}

class _PromoFormSheet extends ConsumerStatefulWidget {
  const _PromoFormSheet({this.promo});

  final ControlPromoCode? promo;

  @override
  ConsumerState<_PromoFormSheet> createState() => _PromoFormSheetState();
}

class _PromoFormSheetState extends ConsumerState<_PromoFormSheet> {
  late final TextEditingController _code;
  late final TextEditingController _value;
  late final TextEditingController _minOrder;
  late final TextEditingController _maxDiscount;
  late final TextEditingController _usageLimit;
  late final TextEditingController _startsAt;
  late final TextEditingController _expiresAt;
  String _type = 'PERCENTAGE';
  bool _isActive = true;
  bool _oncePerCustomer = true;
  bool _busy = false;

  String _dateText(DateTime? value) {
    if (value == null) return '';
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  @override
  void initState() {
    super.initState();
    final p = widget.promo;
    _code = TextEditingController(text: p?.code ?? '');
    _value = TextEditingController(text: p != null ? '${p.value}' : '');
    _minOrder = TextEditingController(
      text: p?.minimumOrderAmount == null ? '' : '${p!.minimumOrderAmount}',
    );
    _maxDiscount = TextEditingController(
      text: p?.maximumDiscount == null ? '' : '${p!.maximumDiscount}',
    );
    _usageLimit = TextEditingController(
      text: p?.usageLimit == null ? '' : '${p!.usageLimit}',
    );
    _startsAt = TextEditingController(text: _dateText(p?.startsAt));
    _expiresAt = TextEditingController(text: _dateText(p?.expiresAt));
    _type = p?.type.isNotEmpty == true ? p!.type : 'PERCENTAGE';
    _isActive = p?.isActive ?? true;
    _oncePerCustomer = p?.oncePerCustomer ?? true;
  }

  @override
  void dispose() {
    _code.dispose();
    _value.dispose();
    _minOrder.dispose();
    _maxDiscount.dispose();
    _usageLimit.dispose();
    _startsAt.dispose();
    _expiresAt.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final code = _code.text.trim();
    final value = num.tryParse(_value.text.trim());
    final minOrder = num.tryParse(_minOrder.text.trim());
    final maxDiscount = num.tryParse(_maxDiscount.text.trim());
    final usageLimit = int.tryParse(_usageLimit.text.trim());
    final startsAt = _startsAt.text.trim();
    final expiresAt = _expiresAt.text.trim();
    if (code.isEmpty || value == null) {
      showActionSnackBar(context, 'Kod va qiymat majburiy', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(promotionsRepositoryProvider);
      if (widget.promo == null) {
        await repo.createPromoCode(
          code: code,
          type: _type,
          value: value,
          isActive: _isActive,
          minimumOrderAmount: minOrder,
          maximumDiscount: maxDiscount,
          usageLimit: usageLimit,
          oncePerCustomer: _oncePerCustomer,
          startsAt: startsAt,
          expiresAt: expiresAt,
        );
      } else {
        await repo.updatePromoCode(
          widget.promo!.id,
          code: code,
          type: _type,
          value: value,
          isActive: _isActive,
          minimumOrderAmount: minOrder,
          maximumDiscount: maxDiscount,
          usageLimit: usageLimit,
          clearUsageLimit: _usageLimit.text.trim().isEmpty,
          oncePerCustomer: _oncePerCustomer,
          startsAt: startsAt,
          expiresAt: expiresAt,
          clearStartsAt: startsAt.isEmpty,
          clearExpiresAt: expiresAt.isEmpty,
        );
      }
      ref.invalidate(promotionsProvider);
      if (!mounted) return;
      showActionSnackBar(context, AppStrings.actionDone);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final id = widget.promo?.id;
    if (id == null) return;
    final ok = await showConfirmDialog(
      context,
      title: AppStrings.delete,
      message: AppStrings.confirmDeletePromo,
      destructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await ref.read(promotionsRepositoryProvider).deletePromoCode(id);
      ref.invalidate(promotionsProvider);
      if (!mounted) return;
      showActionSnackBar(context, AppStrings.actionDone);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Mijoz shu kodni buyurtma berishda yozadi.',
          style: AppTypography.bodySmall,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _code,
          decoration: const InputDecoration(
            labelText: AppStrings.promoCode,
            hintText: 'Masalan WELCOME',
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _type,
          decoration: const InputDecoration(labelText: AppStrings.promoType),
          items: [
            DropdownMenuItem(
              value: 'PERCENTAGE',
              child: Text(AppStrings.promoTypeUz('PERCENTAGE')),
            ),
            DropdownMenuItem(
              value: 'FIXED',
              child: Text(AppStrings.promoTypeUz('FIXED')),
            ),
          ],
          onChanged: _busy ? null : (v) => setState(() => _type = v ?? _type),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _value,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: AppStrings.promoValue),
        ),
        const SizedBox(height: 16),
        Text('Cheklovlar', style: AppTypography.subtitle),
        const SizedBox(height: 4),
        Text(
          'Bo‘sh qoldirilsa, cheklov yo‘q.',
          style: AppTypography.bodySmall,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _minOrder,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Minimal buyurtma, so‘m'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _maxDiscount,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Chegirma chegarasi, so‘m'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _usageLimit,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Jami necha marta',
            hintText: 'Bo‘sh = cheksiz',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _startsAt,
          enabled: !_busy,
          decoration: const InputDecoration(
            labelText: 'Boshlanish',
            hintText: '2026-12-01',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _expiresAt,
          enabled: !_busy,
          decoration: const InputDecoration(
            labelText: 'Tugash',
            hintText: '2026-12-31',
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Har bir odamga bir marta'),
          subtitle: const Text('O‘chiq bo‘lsa, bir odam kodni qayta ishlata oladi'),
          value: _oncePerCustomer,
          onChanged: _busy ? null : (v) => setState(() => _oncePerCustomer = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(AppStrings.active),
          value: _isActive,
          onChanged: _busy ? null : (v) => setState(() => _isActive = v),
        ),
        MutationButton(
          label: AppStrings.save,
          loading: _busy,
          onPressed: _save,
        ),
        if (widget.promo != null) ...[
          const SizedBox(height: 8),
          MutationButton(
            label: AppStrings.delete,
            filled: false,
            destructive: true,
            loading: _busy,
            onPressed: _delete,
          ),
        ],
      ],
    );
  }
}

class _BannerFormSheet extends ConsumerStatefulWidget {
  const _BannerFormSheet({this.banner, this.initialCityId});

  final ControlBanner? banner;
  final String? initialCityId;

  @override
  ConsumerState<_BannerFormSheet> createState() => _BannerFormSheetState();
}

class _BannerFormSheetState extends ConsumerState<_BannerFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _imageUrl;
  late final TextEditingController _link;
  late final TextEditingController _sortOrder;
  bool _isActive = true;
  bool _busy = false;
  String _surface = 'home';
  String? _businessId;
  String? _cityId;
  String? _linkBusinessId;
  late ImageFramingValues _framing;

  @override
  void initState() {
    super.initState();
    final b = widget.banner;
    _title = TextEditingController(text: b?.title ?? '');
    _description = TextEditingController(text: b?.description ?? '');
    _imageUrl = TextEditingController(text: b?.imageUrl ?? '');
    _link = TextEditingController(text: b?.linkUrl ?? '');
    _sortOrder = TextEditingController(text: '${b?.sortOrder ?? 0}');
    _isActive = b?.isActive ?? true;
    final hasBusiness = (b?.businessId ?? '').trim().isNotEmpty;
    if (hasBusiness) {
      _surface = 'menu';
    } else if ((b?.placement ?? '').toUpperCase() == BannerPlacement.dishPicks) {
      _surface = 'picks';
    } else {
      _surface = 'home';
    }
    _businessId = b?.businessId;
    _cityId = b?.cityId ?? widget.initialCityId;
    _framing = b?.framing ?? const ImageFramingValues();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _imageUrl.dispose();
    _link.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final imageUrl = _imageUrl.text.trim();
    if (imageUrl.isEmpty) {
      showActionSnackBar(context, AppStrings.bannerImageRequired, error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(promotionsRepositoryProvider);
      final sortOrder = int.tryParse(_sortOrder.text.trim()) ?? 0;
      final desc = _description.text.trim();
      final businessId = _surface == 'menu' ? (_businessId ?? '').trim() : '';
      if (_surface == 'menu' && businessId.isEmpty) {
        showActionSnackBar(
          context,
          AppStrings.bannerPickBusiness,
          error: true,
        );
        setState(() => _busy = false);
        return;
      }
      final cityId = (_cityId ?? '').trim();
      if (cityId.isEmpty) {
        showActionSnackBar(context, AppStrings.bannerPickCity, error: true);
        setState(() => _busy = false);
        return;
      }
      final placement = _surface == 'menu'
          ? BannerPlacement.businessMenu
          : _surface == 'picks'
              ? BannerPlacement.dishPicks
              : BannerPlacement.canonicalHome;
      if (widget.banner == null) {
        await repo.createBanner(
          imageUrl: imageUrl,
          cityId: cityId,
          title: _title.text.trim(),
          description: desc.isEmpty ? null : desc,
          link: _link.text.trim(),
          linkBusinessId: _linkBusinessId,
          placement: placement,
          sortOrder: sortOrder,
          isActive: _isActive,
          restaurantId: businessId.isEmpty ? null : businessId,
          imageScale: _framing.imageScale,
          imagePositionX: _framing.imagePositionX,
          imagePositionY: _framing.imagePositionY,
        );
      } else {
        await repo.updateBanner(
          widget.banner!.id,
          title: _title.text.trim(),
          description: desc,
          imageUrl: imageUrl,
          cityId: cityId,
          link: _link.text.trim(),
          linkBusinessId: _linkBusinessId,
          placement: placement,
          sortOrder: sortOrder,
          isActive: _isActive,
          restaurantId: businessId,
          imageScale: _framing.imageScale,
          imagePositionX: _framing.imagePositionX,
          imagePositionY: _framing.imagePositionY,
        );
      }
      ref.invalidate(promotionsProvider);
      if (!mounted) return;
      showActionSnackBar(context, AppStrings.actionDone);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final id = widget.banner?.id;
    if (id == null) return;
    final ok = await showConfirmDialog(
      context,
      title: AppStrings.delete,
      message: AppStrings.confirmDeleteBanner,
      destructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await ref.read(promotionsRepositoryProvider).deleteBanner(id);
      ref.invalidate(promotionsProvider);
      if (!mounted) return;
      showActionSnackBar(context, AppStrings.actionDone);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<ControlCity> _cities(WidgetRef ref) {
    return ref.watch(_bannerCitiesProvider).valueOrNull ?? const [];
  }

  String? _selectedCityValue(WidgetRef ref) {
    final cities = _cities(ref);
    if (cities.any((city) => city.id == _cityId)) return _cityId;
    return null;
  }

  Future<void> _pickLink() async {
    final cityId = (_cityId ?? '').trim();
    if (cityId.isEmpty) {
      showActionSnackBar(context, AppStrings.bannerPickCity, error: true);
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _CityBusinessSheet(cityId: cityId),
    );
    if (!mounted || picked == null) return;
    if (picked.isEmpty) {
      setState(() {
        _linkBusinessId = null;
        _link.text = '';
      });
      return;
    }
    final businesses =
        ref.read(_cityBusinessesProvider(cityId)).valueOrNull ?? const [];
    String path = '';
    for (final business in businesses) {
      if (business.id == picked) path = _businessPath(business);
    }
    setState(() {
      _linkBusinessId = picked;
      if (path.isNotEmpty) _link.text = path;
    });
  }

  ImageFramingPreviewKind _previewKind() {
    if (_surface == 'picks') return ImageFramingPreviewKind.dishPicks;
    if (_surface != 'menu') return ImageFramingPreviewKind.homeBanner;
    final businesses =
        ref.watch(_bannerBusinessesProvider).valueOrNull ?? const [];
    for (final business in businesses) {
      if (business.id == _businessId && business.usesSharedCatalog) {
        return ImageFramingPreviewKind.storeMenuBanner;
      }
    }
    return ImageFramingPreviewKind.restaurantMenuBanner;
  }

  @override
  Widget build(BuildContext context) {
    return DetailSheetFooter(
      token: '$_busy-${widget.banner != null}',
      footer: Row(
        children: [
          if (widget.banner != null) ...[
            Expanded(
              child: MutationButton(
                label: AppStrings.delete,
                filled: false,
                destructive: true,
                loading: _busy,
                onPressed: _busy ? null : _delete,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: MutationButton(
              label: AppStrings.save,
              loading: _busy,
              onPressed: _busy ? null : _save,
            ),
          ),
        ],
      ),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ImageUploadField(
          imageUrlController: _imageUrl,
          enabled: !_busy,
          refererPath: '/admin/banners',
          enableFraming: true,
          framingPreviewKind: _previewKind(),
          framing: _framing,
          onFramingChanged: (v) => setState(() => _framing = v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _surface,
          decoration: const InputDecoration(labelText: AppStrings.bannerPageLabel),
          items: const [
            DropdownMenuItem(
              value: 'home',
              child: Text(AppStrings.bannerPageHome),
            ),
            DropdownMenuItem(
              value: 'picks',
              child: Text(AppStrings.bannerPagePicks),
            ),
            DropdownMenuItem(
              value: 'menu',
              child: Text(AppStrings.bannerPageMenu),
            ),
          ],
          onChanged: _busy
              ? null
              : (v) => setState(() => _surface = v ?? 'home'),
        ),
        if (_surface == 'menu') ...[
          const SizedBox(height: 8),
          _BusinessPicker(
            businessId: _businessId,
            enabled: !_busy,
            onChanged: (id) => setState(() => _businessId = id),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: AppStrings.bannerTitle),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _description,
          enabled: !_busy,
          maxLines: 2,
          decoration:
              const InputDecoration(labelText: AppStrings.bannerDescription),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _selectedCityValue(ref),
          decoration: const InputDecoration(labelText: AppStrings.businessCity),
          items: [
            for (final city in _cities(ref))
              DropdownMenuItem(value: city.id, child: Text(city.name)),
          ],
          onChanged: _busy
              ? null
              : (value) => setState(() {
                    _cityId = value;
                    _linkBusinessId = null;
                    _link.text = '';
                  }),
        ),
        const SizedBox(height: 8),
        _LinkPickerField(
          cityId: _cityId,
          businessId: _linkBusinessId,
          linkText: _link.text,
          enabled: !_busy,
          onPick: _pickLink,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _sortOrder,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration:
              const InputDecoration(labelText: AppStrings.bannerSortOrder),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(AppStrings.active),
          value: _isActive,
          onChanged: _busy ? null : (v) => setState(() => _isActive = v),
        ),
      ],
      ),
    );
  }
}
