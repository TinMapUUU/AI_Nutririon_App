import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../domain/coach_models.dart';

class AiCoachScreen extends ConsumerStatefulWidget {
  const AiCoachScreen({super.key});

  @override
  ConsumerState<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends ConsumerState<AiCoachScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(coachControllerProvider.notifier).loadHistory());
    });
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send([String? overrideText]) {
    final text = (overrideText ?? _inputCtrl.text).trim();
    if (text.isEmpty) return;
    if (overrideText == null) _inputCtrl.clear();
    unawaited(ref.read(coachControllerProvider.notifier).sendMessage(text));
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 240,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      subscriptionControllerProvider.select((s) => s.isPremium),
      (previous, next) {
        if (previous != null && previous != next) {
          unawaited(ref.read(coachControllerProvider.notifier).loadHistory());
        }
      },
    );
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final state = ref.watch(coachControllerProvider);
    final isPremium = ref.watch(subscriptionControllerProvider).isPremium;
    final locked = state.isPremiumLocked || !isPremium;

    return SafeScreen(
      applyBottomInset: true,
      appBar: AppBar(title: Text(l10n.coachTitle, style: typography.headline)),
      child: locked
          ? Padding(
              padding: EdgeInsets.all(spacing.lg),
              child: Center(
                child: GreenhouseCard(
                  key: const ValueKey<String>('coach_premium_gate'),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Icon(
                        Icons.psychology_rounded,
                        size: 48,
                        color: colors.brandPrimary,
                      ),
                      SizedBox(height: spacing.md),
                      Text(
                        l10n.coachGateTitle,
                        textAlign: TextAlign.center,
                        style: typography.headline,
                      ),
                      SizedBox(height: spacing.sm),
                      Text(
                        l10n.coachGateBody,
                        textAlign: TextAlign.center,
                        style: typography.bodyMuted,
                      ),
                      SizedBox(height: spacing.lg),
                      GreenhouseButton(
                        key: const ValueKey<String>('coach_unlock_btn'),
                        label: l10n.microUnlockCta,
                        variant: GreenhouseButtonVariant.accent,
                        onPressed: () => context.push(RoutePaths.paywall),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : Column(
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.lg,
                    vertical: spacing.xs,
                  ),
                  color: colors.surfaceElevated,
                  child: Text(
                    l10n.coachSafetyNotice,
                    style: typography.caption,
                  ),
                ),
                Expanded(
                  child: state.isLoadingHistory && state.messages.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          controller: _scrollCtrl,
                          padding: EdgeInsets.all(spacing.lg),
                          children: <Widget>[
                            if (state.messages.isEmpty) ...<Widget>[
                              Text(
                                l10n.coachStarterTitle,
                                style: typography.title,
                              ),
                              SizedBox(height: spacing.sm),
                              Wrap(
                                spacing: spacing.xs,
                                runSpacing: spacing.xs,
                                children: <Widget>[
                                  for (final prompt in <String>[
                                    l10n.coachStarterPrompt1,
                                    l10n.coachStarterPrompt2,
                                    l10n.coachStarterPrompt3,
                                  ])
                                    ActionChip(
                                      label: Text(prompt),
                                      onPressed: state.isSending
                                          ? null
                                          : () => _send(prompt),
                                    ),
                                ],
                              ),
                            ] else
                              for (var i = 0; i < state.messages.length; i++)
                                _MessageBubble(
                                  message: state.messages[i],
                                  showQuickReplies:
                                      i == state.messages.length - 1 &&
                                      !state.isSending,
                                  onTapQuickReply: _send,
                                ),
                            if (state.isSending) ...<Widget>[
                              SizedBox(height: spacing.sm),
                              Row(
                                children: <Widget>[
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: spacing.sm),
                                  Text(
                                    l10n.coachThinking,
                                    style: typography.caption,
                                  ),
                                ],
                              ),
                            ],
                            if (state.errorFailure != null) ...<Widget>[
                              SizedBox(height: spacing.sm),
                              Text(
                                _errorText(state.errorFailure!, l10n),
                                key: const ValueKey<String>(
                                  'coach_error_banner',
                                ),
                                style: typography.caption.copyWith(
                                  color: colors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.md,
                    spacing.xs,
                    spacing.md,
                    spacing.sm,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>('coach_input_field'),
                          controller: _inputCtrl,
                          maxLength: 500,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: l10n.coachInputHint,
                            counterText: '',
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.xs),
                      IconButton.filled(
                        key: const ValueKey<String>('coach_send_btn'),
                        onPressed: state.isSending ? null : () => _send(),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  String _errorText(AppFailure failure, AppLocalizations l10n) =>
      switch (failure) {
        CoachRequestInProgressFailure() => l10n.coachBusyError,
        RateLimitExceededFailure() => l10n.errorRateLimited,
        ServiceUnavailableFailure() => l10n.errorServiceUnavailable,
        NetworkFailure() => l10n.errorNetwork,
        TimeoutFailure() => l10n.errorTimeout,
        _ => l10n.errorUnknown,
      };
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.showQuickReplies,
    required this.onTapQuickReply,
  });

  final CoachMessageModel message;
  final bool showQuickReplies;
  final ValueChanged<String> onTapQuickReply;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    if (message.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: EdgeInsets.only(bottom: spacing.sm, left: 48),
          padding: EdgeInsets.symmetric(
            horizontal: spacing.md,
            vertical: spacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.brandPrimary,
            borderRadius: BorderRadius.circular(spacing.radiusLg),
          ),
          child: Text(
            message.content,
            style: typography.body.copyWith(color: colors.onBrandPrimary),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: spacing.md, right: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GreenhouseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(message.content, style: typography.body),
                if (message.appliedConstraints.isNotEmpty) ...<Widget>[
                  SizedBox(height: spacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final c in message.appliedConstraints)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(
                              spacing.radiusPill,
                            ),
                            border: Border.all(color: colors.borderSubtle),
                          ),
                          child: Text(
                            c.label,
                            style: typography.caption.copyWith(
                              color: colors.brandPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (message.recommendations.isNotEmpty) ...<Widget>[
                  SizedBox(height: spacing.sm),
                  for (final rec in message.recommendations)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: EdgeInsets.all(spacing.sm),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(spacing.radiusSm),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(rec.name, style: typography.label),
                          if (rec.reason.isNotEmpty)
                            Text(rec.reason, style: typography.caption),
                        ],
                      ),
                    ),
                ],
                if (message.disclaimerRequired) ...<Widget>[
                  SizedBox(height: spacing.sm),
                  Container(
                    key: const ValueKey<String>('coach_medical_disclaimer'),
                    padding: EdgeInsets.all(spacing.sm),
                    decoration: BoxDecoration(
                      color: colors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(spacing.radiusSm),
                      border: Border.all(color: colors.warning),
                    ),
                    child: Text(
                      l10n.coachMedicalDisclaimer,
                      style: typography.caption.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showQuickReplies && message.quickReplies.isNotEmpty) ...<Widget>[
            SizedBox(height: spacing.xs),
            Wrap(
              spacing: spacing.xs,
              runSpacing: spacing.xs,
              children: <Widget>[
                for (final reply in message.quickReplies)
                  ActionChip(
                    label: Text(reply),
                    onPressed: () => onTapQuickReply(reply),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
