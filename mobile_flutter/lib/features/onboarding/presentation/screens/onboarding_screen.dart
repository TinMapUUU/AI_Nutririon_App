import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../authentication/presentation/widgets/auth_scaffold.dart';
import '../../domain/onboarding_models.dart';
import '../../domain/tdee_calculator.dart';
import '../../domain/underage_goal.dart';
import '../widgets/activity_habit_picker.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _targetWeightController = TextEditingController();

  int _step = 0;
  UserGender _gender = UserGender.male;
  UserGoal _goal = UserGoal.maintain;
  double _weeklyRate = 0.5;
  DateTime _targetDate = _addDays(84);
  bool _riskAccepted = false;
  ActivityHabitInfo _activityInfo = const ActivityHabitInfo();

  String? _nameError;
  String? _ageError;
  String? _heightError;
  String? _weightError;
  String? _bannerError;
  bool _showUnderageWarning = false;

  static DateTime _addDays(int days) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).add(Duration(days: days));
  }

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authControllerProvider);
    final initialName = auth.backendUser?.name.trim().isNotEmpty == true
        ? auth.backendUser!.name
        : (auth.session?.displayName ?? '');
    _nameController.text = initialName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  int? get _parsedAge => int.tryParse(_ageController.text.trim());

  double? get _parsedHeight =>
      double.tryParse(_heightController.text.trim().replaceAll(',', '.'));

  double? get _parsedWeight =>
      double.tryParse(_weightController.text.trim().replaceAll(',', '.'));

  double? get _parsedTargetWeight {
    final raw = _targetWeightController.text.trim();
    if (raw.isEmpty) return null;
    final parsed = double.tryParse(raw.replaceAll(',', '.'));
    return parsed != null && parsed > 0 ? parsed : null;
  }

  double? get _previewBmr => calculatePreviewBmr(
    gender: _gender,
    weightKg: _parsedWeight,
    heightCm: _parsedHeight,
    age: _parsedAge,
  );

  DeadlineValidationResult? get _deadlineValidation => validateTargetDeadline(
    currentWeightKg: _parsedWeight,
    targetWeightKg: _parsedTargetWeight,
    weeklyRate: _weeklyRate,
    targetDate: _targetDate,
    goal: _goal,
  );

  void _handleNext() {
    final l10n = AppLocalizations.of(context);
    if (_step == 0) {
      final name = _nameController.text.trim();
      final age = _parsedAge;
      final height = _parsedHeight;
      final weight = _parsedWeight;
      final nameErr = name.length < 2 ? l10n.registerNameRequired : null;
      final ageErr = (age == null || age < 10 || age > 100)
          ? l10n.onboardingAgeInvalid
          : null;
      final heightErr = (height == null || height < 100 || height > 250)
          ? l10n.onboardingHeightInvalid
          : null;
      final weightErr = (weight == null || weight < 30 || weight > 200)
          ? l10n.onboardingWeightInvalid
          : null;

      setState(() {
        _nameError = nameErr;
        _ageError = ageErr;
        _heightError = heightErr;
        _weightError = weightErr;
        _bannerError = null;
      });
      if (nameErr != null ||
          ageErr != null ||
          heightErr != null ||
          weightErr != null) {
        return;
      }
      setState(() => _step = 1);
      return;
    }

    if (_step == 1) {
      if (isProactiveUnderageWeightLoss(age: _parsedAge, goal: _goal)) {
        setState(() => _showUnderageWarning = true);
        return;
      }
      final validation = _deadlineValidation;
      if (validation != null &&
          validation.status == DeadlineValidationStatus.danger) {
        return;
      }
      if (validation != null &&
          validation.status == DeadlineValidationStatus.warning &&
          !_riskAccepted) {
        return;
      }
      setState(() => _step = 2);
    }
  }

  Future<void> _handleSubmit() async {
    final l10n = AppLocalizations.of(context);
    final age = _parsedAge;
    final height = _parsedHeight;
    final weight = _parsedWeight;
    if (age == null || height == null || weight == null) return;

    if (isProactiveUnderageWeightLoss(age: age, goal: _goal)) {
      setState(() {
        _showUnderageWarning = true;
        _bannerError = null;
      });
      return;
    }

    final targetDateIso =
        '${_targetDate.year.toString().padLeft(4, '0')}-${_targetDate.month.toString().padLeft(2, '0')}-${_targetDate.day.toString().padLeft(2, '0')}';

    final payload = OnboardingPayload(
      name: _nameController.text.trim(),
      age: age,
      gender: _gender,
      heightCm: height,
      weightKg: weight,
      targetWeightKg: _goal == UserGoal.maintain ? null : _parsedTargetWeight,
      targetDate: _goal == UserGoal.maintain ? null : targetDateIso,
      weeklyGoalKg: _goal == UserGoal.maintain ? null : _weeklyRate,
      goal: _goal,
      activityLevel: getActivityLevelFromInfo(_activityInfo),
      activityType: _activityInfo.toWireActivityTypes(),
      sessionsPerWeek: _activityInfo.isSedentary
          ? null
          : _activityInfo.sessionsPerWeek,
      minutesPerSession: _activityInfo.isSedentary
          ? null
          : _activityInfo.minutesPerSession,
      workoutStyle: _activityInfo.isSedentary
          ? null
          : _activityInfo.workoutStyle.wireValue,
    );

    try {
      await ref
          .read(authControllerProvider.notifier)
          .completeOnboarding(payload);
    } on UnderageWeightLossFailure {
      if (!mounted) return;
      setState(() {
        _showUnderageWarning = true;
        _step = 1;
        _bannerError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _bannerError = l10n.onboardingSubmitFailed);
    }
  }

  void _applySuggest() {
    final target = _parsedTargetWeight;
    final current = _parsedWeight;
    if (target == null || current == null) return;
    final suggested = getSuggestedWeeklyRate(target, current);
    final signedDelta = current - target;
    setState(() {
      _weeklyRate = suggested;
      if (signedDelta > 0.5) {
        _goal = UserGoal.loseWeight;
      } else if (signedDelta < -0.5) {
        _goal = UserGoal.gainMuscle;
      } else {
        _goal = UserGoal.maintain;
      }
      _riskAccepted = false;
      _showUnderageWarning = isProactiveUnderageWeightLoss(
        age: _parsedAge,
        goal: _goal,
      );
    });
  }

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate.isBefore(today) ? today : _targetDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
    );
    if (picked != null && mounted) {
      setState(() {
        _targetDate = picked;
        _riskAccepted = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final auth = ref.watch(authControllerProvider);

    if (auth.holdingOnboardingSummary && auth.backendUser?.profile != null) {
      final previewBmr = _previewBmr ?? 1450;
      final previewTdee = _parsedWeight != null
          ? estimateActivityTdee(
              bmr: previewBmr,
              weightKg: _parsedWeight!,
              info: _activityInfo,
            ).tdee
          : previewBmr * 1.4;
      final snapshot =
          auth.lastWeightGoal ??
          buildPreviewWeightGoalSnapshot(
            bmr: previewBmr,
            tdee: previewTdee,
            goal: _goal,
            weeklyRateKg: _weeklyRate,
          );
      return _ResultPanel(
        snapshot: snapshot,
        onEnterApp: () =>
            ref.read(authControllerProvider.notifier).finishOnboarding(),
        onSignOut: () => ref.read(authControllerProvider.notifier).signOut(),
      );
    }

    final stepLabels = <String>[
      l10n.onboardingStepInfoLabel,
      l10n.onboardingStepGoalLabel,
      l10n.onboardingStepActivityLabel,
      l10n.onboardingStep4Label,
    ];
    final (String stepTitle, String stepSubtitle) = switch (_step) {
      0 => (l10n.onboardingStep1Title, l10n.onboardingStep1Subtitle),
      1 => (l10n.onboardingStep3Title, l10n.onboardingStep3Subtitle),
      _ => (l10n.onboardingStep2Title, l10n.onboardingStep2Subtitle),
    };

    final validation = _deadlineValidation;
    final blockedByDeadline =
        _step == 1 &&
        validation != null &&
        (validation.status == DeadlineValidationStatus.danger ||
            (validation.status == DeadlineValidationStatus.warning &&
                !_riskAccepted));

    return SafeScreen(
      avoidKeyboard: true,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.xl,
          vertical: spacing.lg,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.onboardingStepOf(_step + 1, 4),
                        style: typography.label.copyWith(
                          color: colors.brandPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey<String>('onboarding_sign_out_button'),
                      onPressed: () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                      child: Text(
                        l10n.actionSignOut,
                        style: typography.label.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacing.xs),
                _StepDotsIndicator(currentStep: _step, labels: stepLabels),
                SizedBox(height: spacing.xl),
                Text(stepTitle, style: typography.display),
                SizedBox(height: spacing.xs),
                Text(stepSubtitle, style: typography.bodyMuted),
                SizedBox(height: spacing.xl),
                GreenhouseCard(
                  padding: EdgeInsets.all(spacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (_bannerError != null) ...<Widget>[
                        AuthStatusBanner(
                          message: _bannerError!,
                          kind: AuthBannerKind.error,
                        ),
                        SizedBox(height: spacing.lg),
                      ],
                      if (_showUnderageWarning) ...<Widget>[
                        _UnderageWarningCard(
                          onSwitchToMaintain: () => setState(() {
                            _goal = UserGoal.maintain;
                            _showUnderageWarning = false;
                            _bannerError = null;
                          }),
                        ),
                        SizedBox(height: spacing.lg),
                      ],
                      if (_step == 0) _buildStepInfo(l10n),
                      if (_step == 1) _buildStepGoal(l10n, validation),
                      if (_step == 2)
                        ActivityHabitPicker(
                          value: _activityInfo,
                          bmr: _previewBmr,
                          weightKg: _parsedWeight,
                          onChanged: (next) =>
                              setState(() => _activityInfo = next),
                        ),
                      SizedBox(height: spacing.xl),
                      Wrap(
                        spacing: spacing.md,
                        runSpacing: spacing.md,
                        alignment: WrapAlignment.spaceBetween,
                        children: <Widget>[
                          if (_step > 0)
                            GreenhouseButton(
                              key: const ValueKey<String>(
                                'onboarding_back_button',
                              ),
                              label: l10n.onboardingBack,
                              variant: GreenhouseButtonVariant.secondary,
                              expanded: false,
                              onPressed: auth.isLoading
                                  ? null
                                  : () => setState(() => _step -= 1),
                            ),
                          GreenhouseButton(
                            key: ValueKey<String>(
                              _step < 2
                                  ? 'onboarding_next_button'
                                  : 'onboarding_submit_button',
                            ),
                            label: _step < 2
                                ? l10n.actionContinue
                                : l10n.onboardingCalculateGoal,
                            expanded: _step == 0,
                            onPressed: (auth.isLoading || blockedByDeadline)
                                ? null
                                : (_step < 2 ? _handleNext : _handleSubmit),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepInfo(AppLocalizations l10n) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final bmr = _previewBmr;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AuthTextField(
          key: const ValueKey<String>('onboarding_name_field'),
          controller: _nameController,
          label: l10n.registerNameLabel,
          hint: l10n.registerNamePlaceholder,
          errorText: _nameError,
          prefixIcon: Icons.person_outline_rounded,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
        SizedBox(height: spacing.lg),
        Text(l10n.onboardingGenderLabel, style: typography.label),
        SizedBox(height: spacing.sm),
        Wrap(
          spacing: spacing.sm,
          runSpacing: spacing.sm,
          children: <Widget>[
            _OptionChip(
              key: const ValueKey<String>('gender_male'),
              label: l10n.onboardingGenderMale,
              selected: _gender == UserGender.male,
              onTap: () => setState(() => _gender = UserGender.male),
            ),
            _OptionChip(
              key: const ValueKey<String>('gender_female'),
              label: l10n.onboardingGenderFemale,
              selected: _gender == UserGender.female,
              onTap: () => setState(() => _gender = UserGender.female),
            ),
            _OptionChip(
              key: const ValueKey<String>('gender_other'),
              label: l10n.onboardingGenderOther,
              selected: _gender == UserGender.other,
              onTap: () => setState(() => _gender = UserGender.other),
            ),
          ],
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('onboarding_age_field'),
          controller: _ageController,
          label: l10n.onboardingAgeLabel,
          hint: l10n.onboardingAgeHint,
          errorText: _ageError,
          keyboardType: TextInputType.number,
          prefixIcon: Icons.cake_outlined,
          onChanged: (_) => setState(() => _ageError = null),
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('onboarding_height_field'),
          controller: _heightController,
          label: l10n.onboardingHeightLabel,
          hint: '170',
          errorText: _heightError,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.height_rounded,
          onChanged: (_) => setState(() => _heightError = null),
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('onboarding_weight_field'),
          controller: _weightController,
          label: l10n.onboardingWeightLabel,
          hint: '65',
          errorText: _weightError,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.monitor_weight_outlined,
          onChanged: (_) => setState(() => _weightError = null),
        ),
        if (bmr != null) ...<Widget>[
          SizedBox(height: spacing.lg),
          Container(
            key: const ValueKey<String>('onboarding_live_bmr_pill'),
            padding: EdgeInsets.symmetric(
              horizontal: spacing.md,
              vertical: spacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(spacing.radiusPill),
              border: Border.all(color: colors.brandPrimary),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  Icons.local_fire_department_outlined,
                  size: 16,
                  color: colors.brandPrimary,
                ),
                SizedBox(width: spacing.xs),
                Flexible(
                  child: Text(
                    l10n.onboardingLiveBmrLabel(bmr.round()),
                    style: typography.label.copyWith(
                      color: colors.brandPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStepGoal(
    AppLocalizations l10n,
    DeadlineValidationResult? validation,
  ) {
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final goals = <(UserGoal, String, IconData)>[
      (UserGoal.loseWeight, l10n.onboardingGoalLose, Icons.trending_down),
      (UserGoal.maintain, l10n.onboardingGoalMaintain, Icons.balance_rounded),
      (UserGoal.gainMuscle, l10n.onboardingGoalGain, Icons.fitness_center),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (goal, label, icon) in goals) ...<Widget>[
          _SelectableRowCard(
            key: ValueKey<String>('goal_${goal.wireValue}'),
            label: label,
            icon: icon,
            selected: _goal == goal,
            onTap: () {
              setState(() {
                _goal = goal;
                _riskAccepted = false;
                _showUnderageWarning = isProactiveUnderageWeightLoss(
                  age: _parsedAge,
                  goal: goal,
                );
              });
            },
          ),
          SizedBox(height: spacing.sm),
        ],
        if (_goal == UserGoal.maintain) ...<Widget>[
          SizedBox(height: spacing.sm),
          Text(l10n.onboardingMaintainHint, style: typography.bodyMuted),
        ] else ...<Widget>[
          SizedBox(height: spacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: AuthTextField(
                  key: const ValueKey<String>('onboarding_target_weight_field'),
                  controller: _targetWeightController,
                  label: l10n.onboardingTargetWeightLabel,
                  hint: '60',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  prefixIcon: Icons.flag_outlined,
                  onChanged: (_) => setState(() => _riskAccepted = false),
                ),
              ),
              if (_parsedTargetWeight != null) ...<Widget>[
                SizedBox(width: spacing.sm),
                GreenhouseButton(
                  key: const ValueKey<String>('onboarding_suggest_button'),
                  label: l10n.onboardingSuggestButton,
                  variant: GreenhouseButtonVariant.secondary,
                  expanded: false,
                  onPressed: _applySuggest,
                ),
              ],
            ],
          ),
          SizedBox(height: spacing.lg),
          Text(l10n.onboardingWeeklySpeedLabel, style: typography.label),
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              for (final rate in kWeeklyRateOptions)
                _OptionChip(
                  key: ValueKey<String>('weekly_rate_$rate'),
                  label: '$rate kg',
                  selected: (_weeklyRate - rate).abs() < 0.01,
                  onTap: () => setState(() {
                    _weeklyRate = rate;
                    _riskAccepted = false;
                  }),
                ),
            ],
          ),
          SizedBox(height: spacing.lg),
          Text(l10n.onboardingTargetDateLabel, style: typography.label),
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              for (final weeks in const <int>[4, 8, 12, 16])
                _OptionChip(
                  key: ValueKey<String>('preset_weeks_$weeks'),
                  label: l10n.onboardingDatePresetWeeks(weeks),
                  selected: false,
                  onTap: () => setState(() {
                    _targetDate = _addDays(weeks * 7);
                    _riskAccepted = false;
                  }),
                ),
              _OptionChip(
                label:
                    '${_formatDisplayDate(_targetDate)} · ${l10n.onboardingPickDate}',
                selected: true,
                onTap: _pickTargetDate,
              ),
            ],
          ),
          if (validation != null) ...<Widget>[
            SizedBox(height: spacing.lg),
            _DeadlineValidationPanel(
              validation: validation,
              accepted: _riskAccepted,
              onAcceptChanged: (next) => setState(() => _riskAccepted = next),
              onUseSafeDate: () {
                final parsed = DateTime.tryParse(validation.minDateIso);
                if (parsed != null) {
                  setState(() {
                    _targetDate = parsed;
                    _riskAccepted = false;
                  });
                }
              },
            ),
          ],
        ],
      ],
    );
  }
}

class _StepDotsIndicator extends StatelessWidget {
  const _StepDotsIndicator({required this.currentStep, required this.labels});

  final int currentStep;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final typography = context.ghTypography;
    return Row(
      children: <Widget>[
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: <Widget>[
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= currentStep
                        ? colors.brandPrimary
                        : colors.surfaceElevated,
                    border: Border.all(
                      color: i <= currentStep
                          ? colors.brandPrimary
                          : colors.borderSubtle,
                    ),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: typography.caption.copyWith(
                      color: i <= currentStep
                          ? colors.onBrandPrimary
                          : colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    fontSize: 11,
                    color: i == currentStep
                        ? colors.brandPrimary
                        : colors.textSecondary,
                    fontWeight: i == currentStep
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _UnderageWarningCard extends StatelessWidget {
  const _UnderageWarningCard({required this.onSwitchToMaintain});

  final VoidCallback onSwitchToMaintain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Container(
      key: const ValueKey<String>('onboarding_underage_banner'),
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
        border: Border.all(color: colors.warning),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.onboardingUnderageTitle,
            style: typography.label.copyWith(color: colors.warning),
          ),
          SizedBox(height: spacing.xs),
          Text(l10n.onboardingUnderageMessage, style: typography.bodyMuted),
          SizedBox(height: spacing.md),
          GreenhouseButton(
            key: const ValueKey<String>('onboarding_switch_maintain_button'),
            label: l10n.onboardingSwitchToMaintain,
            variant: GreenhouseButtonVariant.accent,
            onPressed: onSwitchToMaintain,
          ),
        ],
      ),
    );
  }
}

class _DeadlineValidationPanel extends StatelessWidget {
  const _DeadlineValidationPanel({
    required this.validation,
    required this.accepted,
    required this.onAcceptChanged,
    required this.onUseSafeDate,
  });

  final DeadlineValidationResult validation;
  final bool accepted;
  final ValueChanged<bool> onAcceptChanged;
  final VoidCallback onUseSafeDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final parsedMin = DateTime.tryParse(validation.minDateIso);
    final minDateLabel = parsedMin != null
        ? _formatDisplayDate(parsedMin)
        : validation.minDateIso;

    final (
      Color border,
      String title,
      String body,
    ) = switch (validation.status) {
      DeadlineValidationStatus.danger => (
        colors.error,
        l10n.onboardingDeadlineDangerTitle,
        l10n.onboardingDeadlineDangerBody(
          validation.deltaKg.toStringAsFixed(1),
          validation.minWeeks,
          minDateLabel,
        ),
      ),
      DeadlineValidationStatus.warning => (
        colors.warning,
        l10n.onboardingDeadlineWarningTitle,
        l10n.onboardingDeadlineWarningBody(
          validation.actualRate.toStringAsFixed(2),
          validation.maxWeeklyRate.toStringAsFixed(2),
        ),
      ),
      DeadlineValidationStatus.safe => (
        colors.brandPrimary,
        l10n.onboardingDeadlineSafeTitle,
        l10n.onboardingDeadlineSafeBody(
          validation.actualRate.toStringAsFixed(2),
          validation.actualWeeks.toStringAsFixed(1),
          minDateLabel,
        ),
      ),
    };

    return Container(
      key: ValueKey<String>('deadline_panel_${validation.status.name}'),
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: typography.label.copyWith(color: border)),
          SizedBox(height: spacing.xs),
          Text(body, style: typography.bodyMuted),
          if (validation.status == DeadlineValidationStatus.danger) ...<Widget>[
            SizedBox(height: spacing.md),
            GreenhouseButton(
              key: const ValueKey<String>('deadline_use_safe_date_button'),
              label: l10n.onboardingDeadlineChooseSafe(minDateLabel),
              variant: GreenhouseButtonVariant.secondary,
              onPressed: onUseSafeDate,
            ),
          ],
          if (validation.status ==
              DeadlineValidationStatus.warning) ...<Widget>[
            SizedBox(height: spacing.sm),
            CheckboxListTile(
              value: accepted,
              onChanged: (next) => onAcceptChanged(next ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                l10n.onboardingDeadlineAcceptRisk,
                style: typography.caption.copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultPanel extends StatefulWidget {
  const _ResultPanel({
    required this.snapshot,
    required this.onEnterApp,
    required this.onSignOut,
  });

  final WeightGoalSnapshot snapshot;
  final VoidCallback onEnterApp;
  final VoidCallback onSignOut;

  @override
  State<_ResultPanel> createState() => _ResultPanelState();
}

class _ResultPanelState extends State<_ResultPanel> {
  String? _expandedTooltip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final s = widget.snapshot;

    return AuthScaffold(
      title: l10n.onboardingSummaryTitle,
      subtitle: l10n.onboardingSummarySubtitle,
      children: <Widget>[
        Center(
          child: Column(
            children: <Widget>[
              Text(
                '${s.dailyCalorieGoal}',
                key: const ValueKey<String>('onboarding_summary_kcal'),
                style: typography.metricLarge.copyWith(
                  color: colors.brandPrimary,
                ),
              ),
              Text(l10n.onboardingDailyCaloriesUnit, style: typography.caption),
            ],
          ),
        ),
        SizedBox(height: spacing.xl),
        Wrap(
          spacing: spacing.sm,
          runSpacing: spacing.sm,
          alignment: WrapAlignment.spaceEvenly,
          children: <Widget>[
            _MacroSummaryTile(
              label: l10n.homeMacroProtein,
              value: '${s.proteinG} g',
              color: colors.macroProtein,
            ),
            _MacroSummaryTile(
              label: l10n.homeMacroCarbs,
              value: '${s.carbG} g',
              color: colors.macroCarbs,
            ),
            _MacroSummaryTile(
              label: l10n.homeMacroFat,
              value: '${s.fatG} g',
              color: colors.macroFat,
            ),
          ],
        ),
        SizedBox(height: spacing.lg),
        Container(
          padding: EdgeInsets.all(spacing.md),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(spacing.radiusMd),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            children: <Widget>[
              _InfoRow(
                label: 'BMR',
                value: '${s.bmr.round()} kcal',
                onInfo: () => setState(
                  () => _expandedTooltip = _expandedTooltip == 'bmr'
                      ? null
                      : 'bmr',
                ),
              ),
              if (_expandedTooltip == 'bmr') ...<Widget>[
                SizedBox(height: spacing.xs),
                Text(l10n.onboardingBmrTooltip, style: typography.caption),
              ],
              Divider(color: colors.borderSubtle),
              _InfoRow(
                label: 'TDEE',
                value: '${s.tdee.round()} kcal',
                onInfo: () => setState(
                  () => _expandedTooltip = _expandedTooltip == 'tdee'
                      ? null
                      : 'tdee',
                ),
              ),
              if (_expandedTooltip == 'tdee') ...<Widget>[
                SizedBox(height: spacing.xs),
                Text(l10n.onboardingTdeeTooltip, style: typography.caption),
              ],
              Divider(color: colors.borderSubtle),
              _InfoRow(
                label: l10n.onboardingWeeklyRateRow,
                value: '${s.weeklyRateKg.toStringAsFixed(2)} kg / wk',
              ),
            ],
          ),
        ),
        if (!s.isFeasible) ...<Widget>[
          SizedBox(height: spacing.md),
          AuthStatusBanner(
            message:
                '${l10n.onboardingFastGoalTitle}: ${l10n.onboardingFastGoalBody}',
            kind: AuthBannerKind.info,
          ),
        ],
        SizedBox(height: spacing.xl),
        GreenhouseButton(
          key: const ValueKey<String>('onboarding_enter_app_button'),
          label: l10n.onboardingEnterApp,
          onPressed: widget.onEnterApp,
        ),
        SizedBox(height: spacing.md),
        GreenhouseButton(
          label: l10n.actionSignOut,
          variant: GreenhouseButtonVariant.secondary,
          onPressed: widget.onSignOut,
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onInfo});

  final String label;
  final String value;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final typography = context.ghTypography;
    return Row(
      children: <Widget>[
        Expanded(
          child: Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  style: typography.label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ),
              if (onInfo != null)
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  onPressed: onInfo,
                  icon: Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: colors.brandPrimary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(value, style: typography.metricSmall),
      ],
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusPill),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.brandPrimary : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(spacing.radiusPill),
          border: Border.all(
            color: selected ? colors.brandPrimary : colors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: typography.label.copyWith(
            color: selected ? colors.onBrandPrimary : colors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _SelectableRowCard extends StatelessWidget {
  const _SelectableRowCard({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusMd),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.lg,
          vertical: spacing.md,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.surfaceElevated : colors.surfaceCard,
          borderRadius: BorderRadius.circular(spacing.radiusMd),
          border: Border.all(
            color: selected ? colors.brandPrimary : colors.borderSubtle,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 20,
                color: selected ? colors.brandPrimary : colors.textSecondary,
              ),
              SizedBox(width: spacing.md),
            ],
            Expanded(
              child: Text(
                label,
                style: typography.body.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: selected ? colors.brandPrimary : colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroSummaryTile extends StatelessWidget {
  const _MacroSummaryTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Container(
      constraints: const BoxConstraints(minWidth: 112),
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: <Widget>[
          Text(label, style: typography.caption.copyWith(color: color)),
          SizedBox(height: spacing.xs),
          Text(value, style: typography.metricSmall),
        ],
      ),
    );
  }
}

String _formatDisplayDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return '$d/$m/${date.year}';
}
