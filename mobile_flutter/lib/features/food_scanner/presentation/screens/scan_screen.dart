import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/greenhouse_haptics.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../dashboard/domain/dashboard_models.dart';
import '../../domain/scan_models.dart';
import '../widgets/scan_result_card.dart';
import '../widgets/scanner_viewfinder_card.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteCurrent(BatchResultCard target) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.scanDeleteTitle),
        content: Text(l10n.scanDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            key: const ValueKey<String>('scan_delete_confirm_btn'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.diaryDeleteConfirm,
              style: TextStyle(color: context.ghColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ref.read(scanControllerProvider.notifier).deleteResult(target.key);
    final nextActive = ref.read(scanControllerProvider).activeIndex;
    if (_pageController.hasClients) {
      _pageController.jumpToPage(nextActive);
    }
  }

  Future<void> _handleSaveAll() async {
    final l10n = AppLocalizations.of(context);
    final outcome = await ref
        .read(scanControllerProvider.notifier)
        .saveAllPending();
    if (!mounted) return;
    if (outcome.savedCount == 0 && outcome.failedCount == 0) return;
    if (outcome.failedCount > 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.scanPartialSaveError(
                outcome.savedCount,
                outcome.failedCount,
              ),
            ),
          ),
        );
      return;
    }

    unawaited(GreenhouseHaptics.light(context));
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.scanSaveSuccessTitle),
        content: Text(l10n.scanSaveSuccessBody(outcome.savedCount)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.scanStayHere),
          ),
          FilledButton(
            key: const ValueKey<String>('scan_go_diary_btn'),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.go(RoutePaths.diary);
            },
            child: Text(l10n.scanGoToDiary),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final scan = ref.watch(scanControllerProvider);
    final sub = ref.watch(subscriptionControllerProvider);
    final controller = ref.read(scanControllerProvider.notifier);

    if (scan.results.isNotEmpty) {
      return _buildResultsView(
        context: context,
        l10n: l10n,
        scan: scan,
        isPremium: sub.isPremium,
        onReset: controller.resetAll,
        onDeleteCurrent: _confirmDeleteCurrent,
        onPageChanged: controller.setActiveIndex,
        onUpdatePortion: controller.updatePortion,
        onUpdateMealType: controller.updateMealType,
        onSelectItem: controller.selectDetectedItem,
        onToggleItem: controller.toggleDetectedItem,
        onUpdateItemCount: controller.updateDetectedItemCount,
        onUpdateItemPortion: controller.updateDetectedItemPortion,
        onRetry: controller.retryItem,
        onSaveAll: _handleSaveAll,
        onUnlockPremium: () => context.push(RoutePaths.paywall),
      );
    }

    final remaining = sub.usage?.nutritionScan.remaining;
    final limit = sub.usage?.nutritionScan.limit;
    final pickerMsg = _pickerErrorText(scan.pickerError, l10n);
    final screenMsg = _screenErrorText(scan.screenError, l10n);

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(title: Text(l10n.scanTitle, style: typography.headline)),
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                spacing.lg,
                spacing.sm,
                spacing.lg,
                spacing.lg,
              ),
              children: <Widget>[
                Text(l10n.scanSubtitle, style: typography.bodyMuted),
                if (remaining != null && limit != null) ...<Widget>[
                  SizedBox(height: spacing.sm),
                  Wrap(
                    spacing: spacing.sm,
                    runSpacing: spacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Container(
                        key: const ValueKey<String>('scan_quota_pill'),
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.sm,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: remaining == 0
                              ? colors.error.withValues(alpha: 0.14)
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(
                            spacing.radiusPill,
                          ),
                          border: Border.all(
                            color: remaining == 0
                                ? colors.error
                                : colors.borderSubtle,
                          ),
                        ),
                        child: Text(
                          l10n.profileQuotaRemaining(remaining, limit),
                          style: typography.caption.copyWith(
                            color: remaining == 0
                                ? colors.error
                                : colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (remaining <= 1 && !sub.isPremium)
                        TextButton(
                          key: const ValueKey<String>('scan_upgrade_link'),
                          onPressed: () => context.push(RoutePaths.paywall),
                          child: Text(l10n.microUnlockCta),
                        ),
                    ],
                  ),
                ],
                SizedBox(height: spacing.md),
                ScannerViewfinderCard(
                  isScanning: scan.isScanning,
                  uploadProgress: scan.uploadProgress,
                  queuedCount: scan.queue.length,
                ),
                SizedBox(height: spacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: GreenhouseButton(
                        key: const ValueKey<String>('scan_camera_btn'),
                        label: l10n.scanCameraAction,
                        icon: Icons.camera_alt_rounded,
                        onPressed:
                            (scan.isScanning ||
                                scan.queue.length >= kMaxBatchScanSize)
                            ? null
                            : () => controller.pickFromCamera(),
                      ),
                    ),
                    SizedBox(width: spacing.sm),
                    Expanded(
                      child: GreenhouseButton(
                        key: const ValueKey<String>('scan_gallery_btn'),
                        label: l10n.scanGalleryAction,
                        icon: Icons.photo_library_outlined,
                        variant: GreenhouseButtonVariant.secondary,
                        onPressed:
                            (scan.isScanning ||
                                scan.queue.length >= kMaxBatchScanSize)
                            ? null
                            : () => controller.pickFromGallery(),
                      ),
                    ),
                  ],
                ),
                if (scan.hasQuotaBlock) ...<Widget>[
                  SizedBox(height: spacing.md),
                  _QuotaExhaustedBanner(
                    onUpgrade: () => context.push(RoutePaths.paywall),
                  ),
                ] else if (pickerMsg != null || screenMsg != null) ...<Widget>[
                  SizedBox(height: spacing.md),
                  Container(
                    key: const ValueKey<String>('scan_error_banner'),
                    padding: EdgeInsets.all(spacing.sm),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(spacing.radiusMd),
                      border: Border.all(color: colors.error),
                    ),
                    child: Text(
                      pickerMsg ?? screenMsg!,
                      style: typography.caption.copyWith(color: colors.error),
                    ),
                  ),
                ],
                if (scan.queue.isNotEmpty) ...<Widget>[
                  SizedBox(height: spacing.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.scanQueueTitle(
                            scan.queue.length,
                            kMaxBatchScanSize,
                          ),
                          style: typography.title,
                        ),
                      ),
                      TextButton(
                        onPressed: scan.isScanning ? null : controller.resetAll,
                        child: Text(l10n.scanClearQueue),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.sm),
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: scan.queue.length,
                      separatorBuilder: (_, _) => SizedBox(width: spacing.sm),
                      itemBuilder: (context, index) {
                        final draft = scan.queue[index];
                        return Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                spacing.radiusMd,
                              ),
                              child: SizedBox(
                                width: 88,
                                height: 88,
                                child: Image.memory(
                                  draft.bytes,
                                  cacheWidth: 264,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, _, _) => ColoredBox(
                                    color: colors.surfaceElevated,
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (!scan.isScanning)
                              Positioned(
                                top: -6,
                                right: -6,
                                child: Semantics(
                                  button: true,
                                  label: l10n.scanDeleteTitle,
                                  child: InkWell(
                                    key: ValueKey<String>(
                                      'scan_queue_remove_$index',
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () =>
                                        controller.removeFromQueue(draft.id),
                                    child: SizedBox(
                                      width: 32,
                                      height: 32,
                                      child: Center(
                                        child: Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            color: colors.error,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.sm,
              spacing.lg,
              spacing.md,
            ),
            child: GreenhouseButton(
              key: const ValueKey<String>('scan_submit_btn'),
              label: scan.queue.isEmpty
                  ? l10n.scanSubmitEmpty
                  : l10n.scanSubmitCount(scan.queue.length),
              icon: Icons.auto_awesome_rounded,
              variant: GreenhouseButtonVariant.accent,
              isLoading: scan.isScanning,
              onPressed: (scan.queue.isEmpty || scan.isScanning)
                  ? null
                  : () => controller.scanQueue(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsView({
    required BuildContext context,
    required AppLocalizations l10n,
    required ScannerState scan,
    required bool isPremium,
    required VoidCallback onReset,
    required Future<void> Function(BatchResultCard) onDeleteCurrent,
    required ValueChanged<int> onPageChanged,
    required void Function(String, double) onUpdatePortion,
    required void Function(String, MealType) onUpdateMealType,
    required void Function(String, String) onSelectItem,
    required void Function(String, String, bool) onToggleItem,
    required void Function(String, String, int) onUpdateItemCount,
    required void Function(String, String, double) onUpdateItemPortion,
    required Future<void> Function(String) onRetry,
    required Future<void> Function() onSaveAll,
    required VoidCallback onUnlockPremium,
  }) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final visible = scan.visibleResults;
    final pendingSave = scan.pendingSave;
    final totalSaveItems = pendingSave.fold<int>(0, (sum, card) {
      if (isPremium && card.hasMultiItems) {
        return sum + card.includedItems.length;
      }
      return sum + 1;
    });

    if (visible.isEmpty) {
      return SafeScreen(
        applyBottomInset: false,
        appBar: AppBar(title: Text(l10n.scanResultsTitle)),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(spacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.restaurant_outlined,
                  size: 48,
                  color: colors.brandPrimary,
                ),
                SizedBox(height: spacing.md),
                Text(l10n.scanNoResultsLeft, style: typography.title),
                SizedBox(height: spacing.xs),
                Text(
                  l10n.scanNoRefundNote,
                  textAlign: TextAlign.center,
                  style: typography.bodyMuted,
                ),
                SizedBox(height: spacing.lg),
                GreenhouseButton(
                  label: l10n.scanChooseNewPhotos,
                  expanded: false,
                  onPressed: onReset,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final safeIndex = scan.activeIndex.clamp(0, visible.length - 1);
    final currentCard = visible[safeIndex];

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey<String>('scan_results_back_btn'),
          onPressed: onReset,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          '${l10n.scanResultsTitle} (${safeIndex + 1}/${visible.length})',
          style: typography.title,
        ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('scan_delete_btn'),
            tooltip: l10n.diaryDeleteConfirm,
            onPressed: () => onDeleteCurrent(currentCard),
            icon: Icon(Icons.delete_outline_rounded, color: colors.error),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          if (scan.hasQuotaBlock)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.lg),
              child: _QuotaExhaustedBanner(onUpgrade: onUnlockPremium),
            ),
          Expanded(
            child: PageView.builder(
              key: const ValueKey<String>('scan_results_pageview'),
              controller: _pageController,
              itemCount: visible.length,
              onPageChanged: onPageChanged,
              itemBuilder: (context, index) {
                final card = visible[index];
                return ScanResultCard(
                  card: card,
                  isPremium: isPremium,
                  onUpdatePortion: (qty) => onUpdatePortion(card.key, qty),
                  onUpdateMealType: (meal) => onUpdateMealType(card.key, meal),
                  onSelectItem: (itemId) => onSelectItem(card.key, itemId),
                  onToggleItem: (itemId, included) =>
                      onToggleItem(card.key, itemId, included),
                  onUpdateItemCount: (itemId, count) =>
                      onUpdateItemCount(card.key, itemId, count),
                  onUpdateItemPortion: (itemId, qty) =>
                      onUpdateItemPortion(card.key, itemId, qty),
                  onRetry: () => onRetry(card.key),
                  onUnlockPremium: onUnlockPremium,
                );
              },
            ),
          ),
          if (visible.length > 1)
            Padding(
              padding: EdgeInsets.only(bottom: spacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (var i = 0; i < visible.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == safeIndex ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == safeIndex
                            ? colors.brandPrimary
                            : colors.borderSubtle,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.sm,
              spacing.lg,
              spacing.md,
            ),
            child: GreenhouseButton(
              key: const ValueKey<String>('scan_save_all_btn'),
              label: totalSaveItems > 0
                  ? l10n.scanSaveAllCount(totalSaveItems)
                  : l10n.scanAllSaved,
              icon: Icons.check_circle_outline_rounded,
              isLoading: scan.isSaving,
              onPressed: (pendingSave.isEmpty || scan.isSaving)
                  ? null
                  : onSaveAll,
            ),
          ),
        ],
      ),
    );
  }

  String? _pickerErrorText(ScanPickerErrorKind? kind, AppLocalizations l10n) {
    return switch (kind) {
      ScanPickerErrorKind.permissionDenied => l10n.scanErrPermission,
      ScanPickerErrorKind.fileTooLarge => l10n.scanErrFileTooLarge,
      ScanPickerErrorKind.unsupportedFormat => l10n.scanErrUpload,
      ScanPickerErrorKind.unknown => l10n.errorUnknown,
      null => null,
    };
  }

  String? _screenErrorText(AppFailure? failure, AppLocalizations l10n) {
    return switch (failure) {
      NetworkFailure() => l10n.errorNetwork,
      TimeoutFailure() => l10n.errorTimeout,
      RateLimitExceededFailure() => l10n.errorRateLimited,
      UnauthorizedFailure() => l10n.errorUnauthorized,
      ServiceUnavailableFailure() => l10n.errorServiceUnavailable,
      null => null,
      _ => l10n.scanErrGeneric,
    };
  }
}

class _QuotaExhaustedBanner extends StatelessWidget {
  const _QuotaExhaustedBanner({required this.onUpgrade});

  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return GreenhouseCard(
      key: const ValueKey<String>('scan_quota_exhausted_banner'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.lock_clock_rounded, color: colors.warning),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Text(
                  l10n.errorQuotaExhausted,
                  style: typography.label.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          GreenhouseButton(
            key: const ValueKey<String>('scan_quota_upgrade_btn'),
            label: l10n.microUnlockCta,
            variant: GreenhouseButtonVariant.accent,
            onPressed: onUpgrade,
          ),
        ],
      ),
    );
  }
}
