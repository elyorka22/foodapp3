import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../models/city_model.dart';
import '../providers/cities_provider.dart';
import '../providers/selected_city_provider.dart';

/// City name. Tap opens the city list when more than one city exists.
class CitySelector extends ConsumerWidget {
  const CitySelector({super.key, this.centered = false, this.color});

  final bool centered;
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final citiesAsync = ref.watch(citiesProvider);
    final selected = ref.watch(selectedCityProvider);

    final shown = selected?.name.trim();
    final label = shown != null && shown.isNotEmpty ? shown : AppStrings.cityUnavailable;

    return citiesAsync.when(
      loading: () {
        if (shown != null && shown.isNotEmpty) {
          return _CityButton(
            label: shown,
            centered: centered,
            color: color,
          );
        }
        return Container(
          height: 30,
          width: 120,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(8),
          ),
        );
      },
      error: (_, __) => _CityButton(
        label: label,
        centered: centered,
        color: color,
        onTap: () => ref.invalidate(citiesProvider),
      ),
      data: (cities) {
        final resolved = _cityFromList(cities, selected);
        final storedName = ref.read(selectedCityNameProvider);
        if (resolved != null && storedName != resolved.name) {
          Future.microtask(
            () => ref.read(selectedCitySlugProvider.notifier).remember(resolved),
          );
        }
        return _CityButton(
          label: resolved?.name ?? label,
          centered: centered,
          color: color,
          onTap: cities.length <= 1
              ? null
              : () => _openCitySheet(context, ref, cities, resolved?.slug),
        );
      },
    );
  }

  Future<void> _openCitySheet(
    BuildContext context,
    WidgetRef ref,
    List<CityModel> cities,
    String? selectedSlug,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Shaharni tanlang', style: AppTypography.subtitle),
                const SizedBox(height: AppSpacing.md),
                for (final city in cities) ...[
                  _CityTile(
                    city: city,
                    selected: city.slug == selectedSlug,
                    onTap: () async {
                      await ref
                          .read(selectedCitySlugProvider.notifier)
                          .remember(city);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

CityModel? _cityFromList(List<CityModel> cities, CityModel? selected) {
  if (cities.isEmpty) return selected;
  if (selected != null) {
    for (final city in cities) {
      if (city.slug == selected.slug) return city;
    }
  }
  for (final city in cities) {
    if (city.isDefault) return city;
  }
  return cities.first;
}

class _CityButton extends StatelessWidget {
  const _CityButton({
    required this.label,
    this.onTap,
    this.centered = false,
    this.color,
  });

  final String label;
  final VoidCallback? onTap;
  final bool centered;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: centered ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment:
          centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: AppTypography.title.copyWith(
              fontSize: centered ? 22 : 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: color,
            ),
          ),
        ),
      ],
    );

    if (onTap == null) return child;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: child,
      ),
    );
  }
}

class _CityTile extends StatelessWidget {
  const _CityTile({
    required this.city,
    required this.selected,
    required this.onTap,
  });

  final CityModel city;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  city.name,
                  style: AppTypography.subtitle.copyWith(
                    color: selected ? AppColors.primaryDark : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                const Icon(Icons.check_rounded, color: AppColors.primary, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
