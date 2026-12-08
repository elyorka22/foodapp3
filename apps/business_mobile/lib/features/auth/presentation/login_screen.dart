import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/password_text_field.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.restaurant, color: Colors.white, size: 30),
                ),
              ),
              const SizedBox(height: 16),
              Text(AppStrings.login, textAlign: TextAlign.center, style: AppTypography.screen),
              const SizedBox(height: 28),
              Text(AppStrings.loginId, style: AppTypography.bodySmall),
              const SizedBox(height: 8),
              TextField(
                controller: _phone,
                onChanged: (_) => setState(() {}),
                keyboardType: _phone.text.isNotEmpty && RegExp(r'^\d').hasMatch(_phone.text.trim())
                    ? TextInputType.phone
                    : TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                style: AppTypography.body,
                decoration: const InputDecoration(hintText: AppStrings.loginIdHint),
              ),
              const SizedBox(height: 16),
              Text(AppStrings.password, style: AppTypography.bodySmall),
              const SizedBox(height: 8),
              PasswordTextField(
                controller: _password,
                labelText: null,
                hintText: 'Parolni kiriting',
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading || _phone.text.trim().isEmpty || _password.text.isEmpty ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: AppTypography.button,
                ),
                child: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(AppStrings.login),
              ),
              if (kDebugMode) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'API: ${AppConfig.normalizedApiBaseUrl}',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final loginId = _phone.text.trim();
    final password = _password.text;
    if (loginId.isEmpty || password.isEmpty) {
      _showError('Telefon/email va parolni kiriting');
      return;
    }

    setState(() => _loading = true);
    try {
      await ref.read(authStateProvider.notifier).login(loginId, password);
      if (!mounted) return;
      final user = ref.read(authStateProvider).valueOrNull;
      if (user == null) {
        _showError(AppStrings.loginFailed);
        return;
      }
      context.go(user.homeRoute);
    } catch (e) {
      if (mounted) _showError(ApiException.formatError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

