import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../models/member.dart';
import '../state/member_directory.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Builds a screen from the shared [MemberDirectory] with every state
/// handled in ONE place:
///  - first load: spinner
///  - first load failed: message + Retry (never an endless spinner)
///  - loaded: [builder] runs with the members
///  - a later refresh failed: the old data stays visible, with a slim
///    "couldn't refresh" banner and a Retry
class DirectoryView extends StatelessWidget {
  final MemberDirectory directory;
  final Widget Function(BuildContext context, List<Member> members) builder;

  const DirectoryView({super.key, required this.directory, required this.builder});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: directory,
      builder: (context, _) {
        if (!directory.hasLoaded) {
          if (directory.error != null) {
            return LoadErrorState(onRetry: directory.refresh);
          }
          return const Center(child: CircularProgressIndicator(color: AppColors.brandRed));
        }
        final content = builder(context, directory.members);
        if (directory.error == null) return content;
        return Column(
          children: [
            _StaleBanner(onRetry: directory.refresh),
            Expanded(child: content),
          ],
        );
      },
    );
  }
}

/// Full-screen "couldn't load" state with a Retry button.
class LoadErrorState extends StatelessWidget {
  final Future<void> Function() onRetry;
  const LoadErrorState({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.textMuted),
            const SizedBox(height: AppSpacing.md),
            Text(
              strings.loadErrorMessage,
              style: AppTypography.body(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(strings.retryButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaleBanner extends StatelessWidget {
  final Future<void> Function() onRetry;
  const _StaleBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Material(
      color: AppColors.statusExpiringSoon.withValues(alpha: 0.14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(strings.refreshFailedBanner, style: AppTypography.caption()),
            ),
            TextButton(onPressed: onRetry, child: Text(strings.retryButton)),
          ],
        ),
      ),
    );
  }
}
