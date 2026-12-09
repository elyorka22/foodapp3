import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/page_header.dart';
import '../data/help_requests_repository.dart';

final helpRequestsProvider = FutureProvider.autoDispose<List<HelpRequestItem>>((ref) {
  return ref.watch(helpRequestsRepositoryProvider).list();
});

class HelpRequestsScreen extends ConsumerWidget {
  const HelpRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(helpRequestsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(title: AppStrings.navHelpRequests),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(helpRequestsProvider),
            child: requests.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ListView(
                children: [
                  const SizedBox(height: 48),
                  Center(child: Text(ApiException.formatError(error))),
                  TextButton(
                    onPressed: () => ref.invalidate(helpRequestsProvider),
                    child: const Text(AppStrings.retry),
                  ),
                ],
              ),
              data: (items) {
                if (items.isEmpty) {
                  return ListView(
                    children: const [
                      SizedBox(height: 48),
                      Center(child: Text(AppStrings.helpRequestsEmpty)),
                    ],
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) => _HelpRequestCard(item: items[index]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _HelpRequestCard extends ConsumerWidget {
  const _HelpRequestCard({required this.item});

  final HelpRequestItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.phone, style: AppTypography.subtitle),
                  if (item.message.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(item.message, style: AppTypography.body),
                  ],
                  const SizedBox(height: 4),
                  Text(_when(item.createdAt), style: AppTypography.caption),
                ],
              ),
            ),
            if (item.isDone)
              Text(
                AppStrings.helpDone,
                style: AppTypography.caption.copyWith(color: AppColors.success),
              )
            else
              TextButton(
                onPressed: () async {
                  await ref.read(helpRequestsRepositoryProvider).markDone(item.id);
                  ref.invalidate(helpRequestsProvider);
                },
                child: const Text(AppStrings.helpMarkDone),
              ),
          ],
        ),
      ),
    );
  }
}

String _when(String iso) {
  final time = DateTime.tryParse(iso)?.toLocal();
  if (time == null) return '';
  final day = time.day.toString().padLeft(2, '0');
  final month = time.month.toString().padLeft(2, '0');
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$day.$month $hour:$minute';
}
