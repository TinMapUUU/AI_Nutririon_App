import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../authentication/domain/auth_models.dart';
import '../../../authentication/presentation/widgets/auth_scaffold.dart';
import '../../domain/onboarding_models.dart';
import '../../domain/underage_goal.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 3;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _targetWeightController = TextEditingController();

  int _step = 0;
  UserGender _gender = UserGender.male;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  UserGoal _goal = UserGoal.maintain;

  String? _nameError;
  String? _ageError;
  String? _heightError;
  String? _weightError;
  String? _bannerError;
  bool _showUnderageWarning = false;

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

  void _handleNext() {
    final l10n = AppLocalizations.of(context);
    if (_step == 0) {
      final name = _nameController.text.trim();
      final age = _parsedAge;
      final nameErr = name.length < 2 ? l10n.registerNameRequired : null;
      final ageErr = (age == null || age < 10 || age > 100)
          ? l10n.onboardingAgeInvalid
          : null;
      setState(() {
        _nameError = nameErr;
        _ageError = ageErr;
        _bannerError = null;
      });
      if (nameErr != null || ageErr != null) return;
      setState(() => _step = 1);
      return;
    }

    if (_step == 1) {
      final height = _parsedHeight;
      final weight = _parsedWeight;
      final heightErr = (height == null || height <= 0)
          ? l10n.onboardingHeightInvalid
          : null;
      final weightErr = (weight == null || weight <= 0)
          ? l10n.onboardingWeightInvalid
          : null;
      setState(() {
        _heightError = heightErr;
        _weightError = weightErr;
        _bannerError = null;
      });
      if (heightErr != null || weightErr != null) return;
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

    setState(() {
      _showUnderageWarning = false;
      _bannerError = null;
    });

    final payload = OnboardingPayload(
      name: _nameController.text.trim(),
      age: age,
      gender: _gender,
      heightCm: height,
      weightKg: weight,
      targetWeightKg: _parsedTargetWeight,
      goal: _goal,
      activityLevel: _activityLevel,
    );

    try {
      await ref
          .read(authControllerProvider.notifier)
          .completeOnboarding(payload);
    } on UnderageWeightLossFailure {
      if (!mounted) return;
      setState(() {
        _showUnderageWarning = true;
        _bannerError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerError = l10n.onboardingSubmitFailed;
      });
    }
  }

  void _switchToMaintain() {
    setState(() {
      _goal = UserGoal.maintain;
      _showUnderageWarning = false;
      _bannerError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final auth = ref.watch(authControllerProvider);

    if (auth.holdingOnboardingSummary && auth.backendUser?.profile != null) {
      return _OnboardingSummaryView(
        profile: auth.backendUser!.profile!,
        onEnterApp: () {
          ref.read(authControllerProvider.notifier).finishOnboarding();
        },
        onSignOut: () => ref.read(authControllerProvider.notifier).signOut(),
      );
    }

    final (String stepTitle, String stepSubtitle) = switch (_step) {
      0 => (l10n.onboardingStep1Title, l10n.onboardingStep1Subtitle),
      1 => (l10n.onboardingStep2Title, l10n.onboardingStep2Subtitle),
      _ => (l10n.onboardingStep3Title, l10n.onboardingStep3Subtitle),
    };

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
                        l10n.onboardingStepOf(_step + 1, _totalSteps),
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(spacing.radiusPill),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / _totalSteps,
                    minHeight: 6,
                    backgroundColor: colors.surfaceElevated,
                    color: colors.brandPrimary,
                  ),
                ),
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
                        Container(
                          key: const ValueKey<String>(
                            'onboarding_underage_banner',
                          ),
                          padding: EdgeInsets.all(spacing.md),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(
                              spacing.radiusMd,
                            ),
                            border: Border.all(color: colors.warning),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Text(
                                l10n.onboardingUnderageTitle,
                                style: typography.label.copyWith(
                                  color: colors.warning,
                                ),
                              ),
                              SizedBox(height: spacing.xs),
                              Text(
                                l10n.onboardingUnderageMessage,
                                style: typography.bodyMuted,
                              ),
                              SizedBox(height: spacing.md),
                              GreenhouseButton(
                                key: const ValueKey<String>(
                                  'onboarding_switch_maintain_button',
                                ),
                                label: l10n.onboardingSwitchToMaintain,
                                variant: GreenhouseButtonVariant.accent,
                                onPressed: _switchToMaintain,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: spacing.lg),
                      ],
                      if (_step == 0) _buildStep1(l10n),
                      if (_step == 1) _buildStep2(l10n),
                      if (_step == 2) _buildStep3(l10n),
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
                              _step < _totalSteps - 1
                                  ? 'onboarding_next_button'
                                  : 'onboarding_submit_button',
                            ),
                            label: _step < _totalSteps - 1
                                ? l10n.actionContinue
                                : l10n.onboardingCalculateGoal,
                            expanded: _step == 0,
                            onPressed: auth.isLoading
                                ? null
                                : (_step < _totalSteps - 1
                                      ? _handleNext
                                      : _handleSubmit),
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

  Widget _buildStep1(AppLocalizations l10n) {
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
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
        AuthTextField(
          key: const ValueKey<String>('onboarding_age_field'),
          controller: _ageController,
          label: l10n.onboardingAgeLabel,
          hint: l10n.onboardingAgeHint,
          errorText: _ageError,
          keyboardType: TextInputType.number,
          prefixIcon: Icons.cake_outlined,
          onChanged: (_) {
            if (_ageError != null) setState(() => _ageError = null);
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
      ],
    );
  }

  Widget _buildStep2(AppLocalizations l10n) {
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final activityItems = <(ActivityLevel, String)>[
      (ActivityLevel.sedentary, l10n.onboardingActivitySedentary),
      (ActivityLevel.light, l10n.onboardingActivityLight),
      (ActivityLevel.moderate, l10n.onboardingActivityModerate),
      (ActivityLevel.active, l10n.onboardingActivityActive),
      (ActivityLevel.veryActive, l10n.onboardingActivityVeryActive),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AuthTextField(
          key: const ValueKey<String>('onboarding_height_field'),
          controller: _heightController,
          label: l10n.onboardingHeightLabel,
          hint: '170',
          errorText: _heightError,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.height_rounded,
          onChanged: (_) {
            if (_heightError != null) setState(() => _heightError = null);
          },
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
          onChanged: (_) {
            if (_weightError != null) setState(() => _weightError = null);
          },
        ),
        SizedBox(height: spacing.lg),
        AuthTextField(
          key: const ValueKey<String>('onboarding_target_weight_field'),
          controller: _targetWeightController,
          label: l10n.onboardingTargetWeightLabel,
          hint: '62',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixIcon: Icons.flag_outlined,
        ),
        SizedBox(height: spacing.lg),
        Text(l10n.onboardingActivityLabel, style: typography.label),
        SizedBox(height: spacing.sm),
        for (final (level, label) in activityItems) ...<Widget>[
          _SelectableRowCard(
            key: ValueKey<String>('activity_${level.wireValue}'),
            label: label,
            selected: _activityLevel == level,
            onTap: () => setState(() => _activityLevel = level),
          ),
          SizedBox(height: spacing.sm),
        ],
      ],
    );
  }

  Widget _buildStep3(AppLocalizations l10n) {
    final spacing = context.ghSpacing;
    final items = <(UserGoal, String, IconData)>[
      (UserGoal.loseWeight, l10n.onboardingGoalLose, Icons.trending_down),
      (UserGoal.maintain, l10n.onboardingGoalMaintain, Icons.balance_rounded),
      (UserGoal.gainMuscle, l10n.onboardingGoalGain, Icons.fitness_center),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (goal, label, icon) in items) ...<Widget>[
          _SelectableRowCard(
            key: ValueKey<String>('goal_${goal.wireValue}'),
            label: label,
            icon: icon,
            selected: _goal == goal,
            onTap: () {
              setState(() {
                _goal = goal;
                _showUnderageWarning = isProactiveUnderageWeightLoss(
                  age: _parsedAge,
                  goal: goal,
                );
              });
            },
          ),
          SizedBox(height: spacing.sm),
        ],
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
          horizontal: spacing.lg,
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

class _OnboardingSummaryView extends StatelessWidget {
  const _OnboardingSummaryView({
    required this.profile,
    required this.onEnterApp,
    required this.onSignOut,
  });

  final BackendUserProfile profile;
  final VoidCallback onEnterApp;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final kcal = (profile.dailyCalorieGoal ?? 2000).round();
    final waterMl = profile.dailyWaterGoalMl ?? 2000;

    return AuthScaffold(
      title: l10n.onboardingSummaryTitle,
      subtitle: l10n.onboardingSummarySubtitle,
      children: <Widget>[
        Center(
          child: Column(
            children: <Widget>[
              Text(
                '$kcal',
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
              value: '${profile.dailyProteinGoalG ?? 0} g',
              color: colors.macroProtein,
            ),
            _MacroSummaryTile(
              label: l10n.homeMacroCarbs,
              value: '${profile.dailyCarbsGoalG ?? 0} g',
              color: colors.macroCarbs,
            ),
            _MacroSummaryTile(
              label: l10n.homeMacroFat,
              value: '${profile.dailyFatGoalG ?? 0} g',
              color: colors.macroFat,
            ),
            _MacroSummaryTile(
              label: l10n.homeWaterLabel,
              value: '$waterMl ml',
              color: colors.macroWater,
            ),
          ],
        ),
        SizedBox(height: spacing.xxl),
        GreenhouseButton(
          key: const ValueKey<String>('onboarding_enter_app_button'),
          label: l10n.onboardingEnterApp,
          onPressed: onEnterApp,
        ),
        SizedBox(height: spacing.md),
        GreenhouseButton(
          label: l10n.actionSignOut,
          variant: GreenhouseButtonVariant.secondary,
          onPressed: onSignOut,
        ),
      ],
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
