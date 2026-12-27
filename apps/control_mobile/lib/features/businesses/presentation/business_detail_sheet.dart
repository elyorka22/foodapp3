import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_uz.dart';
import '../../../shared/widgets/action_feedback.dart';
import '../../../shared/widgets/owner_phone_field.dart';
import '../../../shared/widgets/mutation_button.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../catalog/data/catalog_repository.dart';
import '../data/businesses_repository.dart';
import '../data/restaurant_model.dart';
import 'businesses_screen.dart';
import 'venue_map_screen.dart';

class BusinessDetailSheet extends ConsumerStatefulWidget {
  const BusinessDetailSheet({super.key, required this.restaurant});

  final ControlRestaurant restaurant;

  @override
  ConsumerState<BusinessDetailSheet> createState() =>
      _BusinessDetailSheetState();
}

class _BusinessDetailSheetState extends ConsumerState<BusinessDetailSheet> {
  late ControlRestaurant _restaurant;
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _lat;
  late final TextEditingController _lng;
  final _ownerLogin = TextEditingController();
  final _ownerPassword = TextEditingController();
  final _ownerName = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _restaurant = widget.restaurant;
    _name = TextEditingController(text: widget.restaurant.name);
    _phone = TextEditingController(text: widget.restaurant.phone ?? '');
    _address =
        TextEditingController(text: widget.restaurant.branchAddress ?? '');
    _lat = TextEditingController(text: _coordText(widget.restaurant.latitude));
    _lng = TextEditingController(text: _coordText(widget.restaurant.longitude));
    _ownerLogin.text = ownerDigitsFromLogin(widget.restaurant.ownerLogin);
    _ownerName.text = widget.restaurant.ownerFullName ?? '';
  }

  Future<void> _copyValue(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) showActionSnackBar(context, AppStrings.copiedValue);
  }

  String _coordText(double? value) {
    if (value == null) return '';
    return value.toString();
  }

  double? _readCoord(String text) {
    final trimmed = text.trim().replaceAll(',', '.');
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    _ownerLogin.dispose();
    _ownerPassword.dispose();
    _ownerName.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      ref.invalidate(businessesListProvider);
      if (mounted) showActionSnackBar(context, AppStrings.actionDone);
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickOnMap() async {
    final picked = await Navigator.of(context).push<VenueMapPick>(
      MaterialPageRoute(
        builder: (_) => VenueMapScreen(
          latitude: _readCoord(_lat.text),
          longitude: _readCoord(_lng.text),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _lat.text = picked.latitude.toStringAsFixed(6);
      _lng.text = picked.longitude.toStringAsFixed(6);
    });
  }

  Future<void> _saveQuickEdit() async {
    final latText = _lat.text.trim();
    final lngText = _lng.text.trim();
    final lat = _readCoord(latText);
    final lng = _readCoord(lngText);
    final coordsFilled = latText.isNotEmpty || lngText.isNotEmpty;
    final coordsOk = lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
    if (coordsFilled && (latText.isEmpty || lngText.isEmpty || !coordsOk)) {
      showActionSnackBar(context, AppStrings.coordinatesInvalid, error: true);
      return;
    }

    await _run(() async {
      final updated = await ref.read(businessesRepositoryProvider).updateRestaurant(
            _restaurant.id,
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            branchAddress: _address.text.trim(),
            latitude: lat,
            longitude: lng,
          );
      if (mounted) {
        setState(() => _restaurant = updated.withOwnerFrom(_restaurant));
      }
    });
  }

  Future<void> _setApproval(String status) async {
    await _run(() async {
      await ref.read(businessesRepositoryProvider).updateApproval(
            _restaurant.id,
            status: status,
          );
      final active = status == 'APPROVED'
          ? true
          : status == 'REJECTED'
              ? false
              : _restaurant.isActive;
      if (mounted) {
        setState(() {
          _restaurant = _restaurant.withApproval(
            approvalStatus: status,
            isActive: active,
          );
        });
      }
    });
  }

  Future<void> _setActive(bool active) async {
    await _run(() async {
      final updated = await ref.read(businessesRepositoryProvider).updateRestaurant(
            _restaurant.id,
            isActive: active,
          );
      if (mounted) {
        setState(() => _restaurant = updated.withOwnerFrom(_restaurant));
      }
    });
  }

  Future<void> _enrollCatalog() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(catalogRepositoryProvider)
          .enrollCatalog(businessId: _restaurant.id);
      final created = result['created'];
      final skipped = result['skipped'];
      if (mounted) {
        showActionSnackBar(
          context,
          '${AppStrings.enrollCatalogDone}: +$created'
          '${skipped != null ? ' (skip: $skipped)' : ''}',
        );
      }
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createOwner() async {
    final login = ownerPhoneFromDigits(_ownerLogin.text);
    final password = _ownerPassword.text.trim();
    if (login == null) {
      showActionSnackBar(context, AppStrings.ownerPhoneInvalid, error: true);
      return;
    }
    if (password.length < 6) {
      showActionSnackBar(context, 'Parol kamida 6 belgi', error: true);
      return;
    }
    await _run(() async {
      await ref.read(businessesRepositoryProvider).createOwnerAccount(
            _restaurant.id,
            login: login,
            password: password,
            fullName: _ownerName.text.trim(),
          );
      if (mounted) {
        setState(() {
          _restaurant = _restaurant.withOwner(
            ownerLogin: login,
            ownerPassword: password,
            ownerFullName: _ownerName.text.trim(),
          );
        });
      }
      _ownerPassword.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_restaurant.name, style: AppTypography.subtitle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusChip(
              status: _restaurant.isActive ? 'APPROVED' : 'REJECTED',
              label: _restaurant.isActive ? AppStrings.active : AppStrings.inactive,
            ),
            StatusChip(
              status: _restaurant.approvalStatus,
              label: AppStrings.approvalUz(_restaurant.approvalStatus),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(AppStrings.approvalStatus, style: AppTypography.subtitle),
        const SizedBox(height: 8),
        MutationButton(
          label: AppStrings.approve,
          loading: _busy,
          onPressed: _restaurant.approvalStatus == 'APPROVED'
              ? null
              : () => _setApproval('APPROVED'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MutationButton(
              label: AppStrings.suspend,
              filled: false,
              loading: _busy,
              onPressed: _restaurant.approvalStatus == 'SUSPENDED'
                  ? null
                  : () => _setApproval('SUSPENDED'),
            ),
            MutationButton(
              label: AppStrings.reject,
              filled: false,
              destructive: true,
              loading: _busy,
              onPressed: _restaurant.approvalStatus == 'REJECTED'
                  ? null
                  : () => _setApproval('REJECTED'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          [
            '${_restaurant.ordersCount} buyurtma',
            formatMoney(_restaurant.revenue),
            '${_restaurant.productsCount} mahsulot',
          ].join(' · '),
          style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        Text(AppStrings.businessTypeLabel, style: AppTypography.subtitle),
        const SizedBox(height: 8),
        InputDecorator(
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            enabled: false,
          ),
          child: Text(
            _restaurant.businessTypeName?.trim().isNotEmpty == true
                ? _restaurant.businessTypeName!
                : '—',
            style: AppTypography.body,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.businessTypeLockedHint,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        if (_restaurant.usesSharedCatalog) ...[
          const SizedBox(height: 12),
          MutationButton(
            label: AppStrings.enrollCatalog,
            loading: _busy,
            onPressed: _enrollCatalog,
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.sharedCatalogHint,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MutationButton(
              label: AppStrings.setActive,
              filled: false,
              loading: _busy,
              onPressed: _restaurant.isActive ? null : () => _setActive(true),
            ),
            MutationButton(
              label: AppStrings.setInactive,
              filled: false,
              destructive: true,
              loading: _busy,
              onPressed: !_restaurant.isActive ? null : () => _setActive(false),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(AppStrings.edit, style: AppTypography.subtitle),
        const SizedBox(height: 8),
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: AppStrings.nameLabel),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _phone,
          decoration: const InputDecoration(labelText: AppStrings.phoneLabel),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _address,
          decoration: const InputDecoration(labelText: AppStrings.addressLabel),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pickOnMap,
          icon: const Icon(Icons.map_outlined),
          label: const Text(AppStrings.setCoordinates),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _lat,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: const InputDecoration(labelText: AppStrings.latitudeLabel),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _lng,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: const InputDecoration(labelText: AppStrings.longitudeLabel),
        ),
        const SizedBox(height: 12),
        MutationButton(
          label: AppStrings.save,
          loading: _busy,
          onPressed: _saveQuickEdit,
        ),
        const SizedBox(height: 24),
        Text(AppStrings.ownerAccount, style: AppTypography.subtitle),
        const SizedBox(height: 8),
        _OwnerCredentialRow(
          label: AppStrings.ownerLogin,
          value: _restaurant.ownerLogin,
          onCopy: _copyValue,
        ),
        const SizedBox(height: 8),
        _OwnerCredentialRow(
          label: AppStrings.ownerPassword,
          value: _restaurant.ownerPassword,
          emptyText: AppStrings.ownerPasswordUnknown,
          onCopy: _copyValue,
        ),
        const SizedBox(height: 12),
        OwnerPhoneField(controller: _ownerLogin, enabled: !_busy),
        const SizedBox(height: 8),
        TextField(
          controller: _ownerPassword,
          obscureText: false,
          decoration: const InputDecoration(labelText: AppStrings.ownerPassword),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _ownerName,
          decoration: const InputDecoration(labelText: AppStrings.ownerFullName),
        ),
        const SizedBox(height: 12),
        MutationButton(
          label: (_restaurant.ownerLogin != null &&
                  _restaurant.ownerLogin!.isNotEmpty)
              ? AppStrings.saveOwnerAccount
              : AppStrings.createOwnerAccount,
          icon: Icons.person_add_alt,
          filled: false,
          loading: _busy,
          onPressed: _createOwner,
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _OwnerCredentialRow extends StatelessWidget {
  const _OwnerCredentialRow({
    required this.label,
    required this.value,
    required this.onCopy,
    this.emptyText = '—',
  });

  final String label;
  final String? value;
  final String emptyText;
  final Future<void> Function(String value) onCopy;

  @override
  Widget build(BuildContext context) {
    final text = value?.trim() ?? '';
    final hasValue = text.isNotEmpty;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(
              hasValue ? text : emptyText,
              style: AppTypography.body.copyWith(
                color: hasValue ? null : AppColors.textSecondary,
              ),
            ),
          ),
          if (hasValue)
            IconButton(
              tooltip: AppStrings.copyValue,
              onPressed: () => onCopy(text),
              icon: const Icon(Icons.copy, size: 18),
            ),
        ],
      ),
    );
  }
}
