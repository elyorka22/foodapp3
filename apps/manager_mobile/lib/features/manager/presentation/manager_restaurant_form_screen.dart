import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../../shared/models/working_hour_model.dart';
import '../../../shared/widgets/password_text_field.dart';
import '../../../shared/widgets/food_app_button.dart';
import '../../../shared/widgets/section_panel.dart';
import '../../../core/utils/safe_area_padding.dart';
import '../../../core/utils/time_format.dart';
import '../../../shared/widgets/time_am_pm_field.dart';
import '../../restaurant/data/restaurant_repository.dart';
import 'manager_restaurants_screen.dart';
import 'venue_map_screen.dart';

class ManagerRestaurantFormScreen extends ConsumerStatefulWidget {
  const ManagerRestaurantFormScreen({super.key, this.restaurantId});

  final String? restaurantId;

  @override
  ConsumerState<ManagerRestaurantFormScreen> createState() =>
      _ManagerRestaurantFormScreenState();
}

class _ManagerRestaurantFormScreenState extends ConsumerState<ManagerRestaurantFormScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _ownerLogin = TextEditingController();
  final _ownerFullName = TextEditingController();
  final _ownerPassword = TextEditingController();
  String _closedFrom24 = '01:00';
  String _closedUntil24 = '09:00';
  bool _isActive = true;
  bool _closedSunday = false;
  bool _loading = false;
  bool _initialized = false;
  String _vertical = 'restaurant';
  bool _hasOwnerAccount = false;

  String _originalOwnerLogin = '';

  bool get _isEdit => widget.restaurantId != null;
  bool get _isStore => _vertical == 'store';

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    _ownerLogin.dispose();
    _ownerFullName.dispose();
    _ownerPassword.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final extra = GoRouterState.of(context).extra;
    if (extra is String && (extra == 'store' || extra == 'restaurant')) {
      _vertical = extra;
    }

    if (_isEdit) {
      final repo = ref.read(restaurantRepositoryProvider);
      final restaurant = await repo.fetchRestaurant(widget.restaurantId!);
      final hours = await repo.fetchWorkingHours(widget.restaurantId!);

      _name.text = restaurant.name;
      _phone.text = restaurant.phone ?? '';
      _address.text = restaurant.branchAddress ?? '';
      _lat.text = restaurant.latitude?.toString() ?? '';
      _lng.text = restaurant.longitude?.toString() ?? '';
      _isActive = restaurant.isActive;
      _ownerLogin.text = _ownerDigits(restaurant.ownerLogin);
      _originalOwnerLogin = _ownerPhone(restaurant.ownerLogin) ?? '';
      _ownerFullName.text = restaurant.ownerFullName ?? '';
      // Never prefill passwords — API no longer returns recoverable passwords.
      _ownerPassword.clear();
      _hasOwnerAccount = (restaurant.ownerLogin ?? '').trim().isNotEmpty;
      _vertical = restaurant.isStore ? 'store' : 'restaurant';

      if (hours.isNotEmpty) {
        final sample = hours.firstWhere((h) => !h.isClosed, orElse: () => hours.first);
        _closedFrom24 = normalizeWorkingHourTime(sample.closedFrom, fallback: '01:00');
        _closedUntil24 = normalizeWorkingHourTime(sample.closedUntil, fallback: '09:00');
        _closedSunday = hours.any((h) => h.dayOfWeek == 0 && h.isClosed);
      }
    }

    if (mounted) setState(() => _initialized = true);
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit
        ? (_isStore ? AppStrings.editStore : AppStrings.editRestaurant)
        : (_isStore ? AppStrings.createStore : AppStrings.createRestaurant);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: !_initialized
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: scrollSafePadding(
                  context,
                  base: const EdgeInsets.all(AppSpacing.xxl),
                ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _name,
                          decoration: InputDecoration(
                            labelText: _isStore
                                ? AppStrings.storeName
                                : AppStrings.restaurantName,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: AppStrings.restaurantPhone,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _address,
                          decoration: const InputDecoration(
                            labelText: AppStrings.restaurantAddress,
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _pickOnMap,
                          icon: const Icon(Icons.map_outlined),
                          label: const Text(AppStrings.setCoordinates),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _lat,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: AppStrings.latitudeLabel,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _lng,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: AppStrings.longitudeLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SectionPanel(
                    title: AppStrings.workingHours,
                    subtitle: AppStrings.closedHoursHint,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TimeAmPmField(
                                labelText: AppStrings.closedFrom,
                                hintText: AppStrings.closedFromHint,
                                value24: _closedFrom24,
                                onChanged: (v) =>
                                    setState(() => _closedFrom24 = v),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: TimeAmPmField(
                                labelText: AppStrings.closedUntil,
                                hintText: AppStrings.closedUntilHint,
                                value24: _closedUntil24,
                                onChanged: (v) =>
                                    setState(() => _closedUntil24 = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(AppStrings.closedSunday),
                          value: _closedSunday,
                          onChanged: (v) =>
                              setState(() => _closedSunday = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SectionPanel(
                    title: _isEdit
                        ? AppStrings.ownerAccountSection
                        : AppStrings.ownerAccountSectionCreate,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                  if (_isEdit && !_hasOwnerAccount) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Text(
                        AppStrings.noOwnerAccountHint,
                        style: AppTypography.caption.copyWith(
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  TextField(
                    controller: _ownerFullName,
                    readOnly: _isEdit && _hasOwnerAccount,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: AppStrings.ownerFullName,
                      hintText: AppStrings.ownerFullNameHint,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _ownerLogin,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    decoration: const InputDecoration(
                      labelText: AppStrings.ownerLogin,
                      prefixText: '+998 ',
                      hintText: AppStrings.ownerLoginHint,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PasswordTextField(
                    controller: _ownerPassword,
                    labelText: _isEdit && _hasOwnerAccount
                        ? AppStrings.newOwnerPassword
                        : AppStrings.ownerPassword,
                  ),
                  if (_isEdit && _hasOwnerAccount) ...[
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.newOwnerPasswordHint,
                      style: AppTypography.caption,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(AppStrings.active),
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FoodAppButton(
                    label: AppStrings.save,
                    isLoading: _loading,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
      ),
    );
  }

  List<WorkingHourModel> _buildWorkingHours() {
    return buildWeeklyHours(
      closedFrom: normalizeWorkingHourTime(_closedFrom24, fallback: '01:00'),
      closedUntil: normalizeWorkingHourTime(_closedUntil24, fallback: '09:00'),
      closedSunday: _closedSunday,
    );
  }

  String _ownerDigits(String? login) {
    final digits = (login ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('998') && digits.length >= 12) {
      return digits.substring(3, 12);
    }
    if (digits.length == 9) return digits;
    return '';
  }

  String? _ownerPhone(String? raw) {
    final digits = _ownerDigits(raw);
    if (digits.length != 9) return null;
    return '+998$digits';
  }

  ({String? login, String? password, String? fullName}) _ownerPayload() {
    final login = _ownerPhone(_ownerLogin.text) ?? '';
    final password = _ownerPassword.text;
    final fullName = _ownerFullName.text.trim().isNotEmpty
        ? _ownerFullName.text.trim()
        : _name.text.trim();

    if (!_isEdit) {
      return (login: login, password: password, fullName: fullName);
    }

    if (!_hasOwnerAccount) {
      if (login.isEmpty && password.isEmpty) {
        return (login: null, password: null, fullName: null);
      }
      return (
        login: login,
        password: password.isNotEmpty ? password : null,
        fullName: fullName,
      );
    }

    final loginChanged = login.isNotEmpty && login != _originalOwnerLogin;
    final passwordChange = password.isNotEmpty;
    if (!loginChanged && !passwordChange) {
      return (login: null, password: null, fullName: null);
    }

    return (
      login: loginChanged ? login : null,
      password: passwordChange ? password : null,
      fullName: null,
    );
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

  double? _readCoord(String text) {
    final trimmed = text.trim().replaceAll(',', '.');
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  ({double? lat, double? lng})? _readLocation() {
    final latText = _lat.text.trim();
    final lngText = _lng.text.trim();
    final lat = _readCoord(latText);
    final lng = _readCoord(lngText);
    final filled = latText.isNotEmpty || lngText.isNotEmpty;
    final ok = lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
    if (filled && (latText.isEmpty || lngText.isEmpty || !ok)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.coordinatesInvalid)),
      );
      return null;
    }
    return (lat: lat, lng: lng);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    final location = _readLocation();
    if (location == null) return;

    final digits = _ownerLogin.text.replaceAll(RegExp(r'\D'), '');
    final login = _ownerPhone(_ownerLogin.text);
    final password = _ownerPassword.text;
    if (digits.isNotEmpty && login == null) {
      _showAccountError();
      return;
    }

    if (!_isEdit) {
      if (login == null || password.length < 6) {
        _showAccountError();
        return;
      }
    } else if (!_hasOwnerAccount && (login != null || password.isNotEmpty) && (login == null || password.length < 6)) {
      _showAccountError();
      return;
    } else if (_hasOwnerAccount && password.isNotEmpty && password.length < 6) {
      _showAccountError();
      return;
    }

    setState(() => _loading = true);
    try {
      final hours = _buildWorkingHours();
      final kind = _isStore ? 'STORE' : 'RESTAURANT';
      final owner = _ownerPayload();
      final repo = ref.read(restaurantRepositoryProvider);

      if (_isEdit) {
        final model = RestaurantModel(
          id: widget.restaurantId!,
          name: _name.text.trim(),
          kind: kind,
          phone: _phone.text.trim(),
          branchAddress: _address.text.trim(),
          latitude: location.lat,
          longitude: location.lng,
          isActive: _isActive,
          workingHours: hours,
        );
        await repo.updateRestaurant(model);

        final needsOwnerCreate = !_hasOwnerAccount &&
            owner.login != null &&
            owner.login!.isNotEmpty &&
            owner.password != null &&
            owner.password!.isNotEmpty;

        if (needsOwnerCreate) {
          await repo.syncOwnerAccount(
            restaurantId: widget.restaurantId!,
            login: owner.login!,
            password: owner.password!,
            fullName: owner.fullName,
          );
        } else if (_hasOwnerAccount &&
            owner.password != null &&
            owner.password!.isNotEmpty) {
          final login = (owner.login != null && owner.login!.isNotEmpty)
              ? owner.login!
              : _originalOwnerLogin;
          if (login.isNotEmpty) {
            await repo.syncOwnerAccount(
              restaurantId: widget.restaurantId!,
              login: login,
              password: owner.password!,
              fullName: owner.fullName,
            );
          } else {
            await repo.resetOwnerPassword(widget.restaurantId!, owner.password!);
          }
        }
      } else {
        final model = RestaurantModel(
          id: '',
          name: _name.text.trim(),
          kind: kind,
          phone: _phone.text.trim(),
          branchAddress: _address.text.trim(),
          latitude: location.lat,
          longitude: location.lng,
          isActive: _isActive,
          ownerLogin: owner.login,
          ownerPassword: owner.password,
          ownerFullName: owner.fullName,
          workingHours: hours,
        );
        await ref.read(restaurantRepositoryProvider).createRestaurant(model);
      }

      ref.invalidate(restaurantsListProvider);
      ref.invalidate(storesListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.saved)),
      );
      context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.formatError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showAccountError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('+998 dan keyin 9 ta raqam va parol (kamida 6 belgi) kerak'),
      ),
    );
  }
}
