import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/public_settings_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/phone_util.dart';
import '../../../shared/widgets/customer_page.dart';
import '../../../shared/widgets/food_app_button.dart';
import '../../../shared/widgets/uz_phone_field.dart';
import '../data/help_request_repository.dart';

enum ProfileContactKind { help, partnership }

class ProfileContactScreen extends ConsumerWidget {
  const ProfileContactScreen({
    super.key,
    required this.kind,
  });

  final ProfileContactKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(publicSettingsProvider);

    if (kind == ProfileContactKind.help) {
      return const _HelpRequestPage();
    }

    return settings.when(
      data: (data) {
        final title = AppStrings.partnership;
        final phone = data.partnershipPhone.trim();

        return CustomerPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.subtitle.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              CustomerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppStrings.contactViaPhone,
                      style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (phone.isNotEmpty)
                      _ContactTile(
                        icon: Icons.phone_outlined,
                        iconColor: AppColors.primary,
                        backgroundColor: AppColors.primarySoft,
                        label: phone,
                        onTap: () => _openUrl(
                          context,
                          Uri(scheme: 'tel', path: phone.replaceAll(' ', '')).toString(),
                        ),
                      )
                    else
                      Text(
                        AppStrings.contactNotConfigured,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FoodAppButton(
                label: AppStrings.back,
                variant: FoodAppButtonVariant.secondary,
                onPressed: () => context.pop(),
              ),
            ],
          ),
        );
      },
      loading: () => const CustomerPage(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => CustomerPage(
        title: AppStrings.help,
        child: Text(AppStrings.errorGeneric, style: AppTypography.bodySmall),
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(url)),
      );
    }
  }
}

class _HelpRequestPage extends ConsumerStatefulWidget {
  const _HelpRequestPage();

  @override
  ConsumerState<_HelpRequestPage> createState() => _HelpRequestPageState();
}

class _HelpRequestPageState extends ConsumerState<_HelpRequestPage> {
  final _phone = TextEditingController();
  final _problem = TextEditingController();
  var _sending = false;

  @override
  void dispose() {
    _phone.dispose();
    _problem.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final phone = normalizePhone(_phone.text);
    final problem = _problem.text.trim();
    if (!isValidUzPhone(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.phoneInvalid)),
      );
      return;
    }
    if (problem.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.helpProblem)),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(helpRequestRepositoryProvider).send(phone, problem);
      if (!mounted) return;
      _phone.clear();
      _problem.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.helpRequestSent)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.errorGeneric)),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomerPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  AppStrings.help,
                  style: AppTypography.subtitle.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          CustomerCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.helpLeavePhone,
                  style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.helpWeWillCall,
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                UzPhoneField(controller: _phone),
                const SizedBox(height: AppSpacing.md),
                CustomerTextField(
                  controller: _problem,
                  placeholder: AppStrings.helpProblem,
                  maxLines: 3,
                  maxLength: 300,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: AppSpacing.md),
                FoodAppButton(
                  label: AppStrings.helpSend,
                  onPressed: _sending ? null : _send,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FoodAppButton(
            label: AppStrings.back,
            variant: FoodAppButtonVariant.secondary,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
