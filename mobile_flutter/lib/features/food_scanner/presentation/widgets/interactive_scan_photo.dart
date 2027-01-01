import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/greenhouse_haptics.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../domain/scan_models.dart';

/// Interactive scanned meal photo with compact circular numbered pins (`1..N`)
/// for Premium users, locked pins (`🔒`) for Free users, an edge-aware active
/// tooltip (preventing right/left/top clipping), and synchronized dish chips
/// directly underneath for crowded plates.
class InteractiveScanPhoto extends StatefulWidget {
  const InteractiveScanPhoto({
    required this.imageBytes,
    required this.items,
    required this.overrides,
    required this.selectedItemId,
    required this.isPremium,
    required this.saved,
    required this.cardImageIndex,
    required this.onSelectItem,
    required this.onUnlockPremium,
    this.confidence,
    this.isLowConfidence = false,
    super.key,
  });

  final Uint8List imageBytes;
  final List<AiScanDetectedItemModel> items;
  final Map<String, DetectedItemOverride> overrides;
  final String? selectedItemId;
  final bool isPremium;
  final bool saved;
  final double? confidence;
  final bool isLowConfidence;
  final int cardImageIndex;
  final ValueChanged<String> onSelectItem;
  final VoidCallback onUnlockPremium;

  @override
  State<InteractiveScanPhoto> createState() => _InteractiveScanPhotoState();
}

class _InteractiveScanPhotoState extends State<InteractiveScanPhoto>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant InteractiveScanPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.saved != widget.saved) {
      _syncPulse();
    }
  }

  void _syncPulse() {
    _reduceMotion = context.shouldReduceMotion;
    if (_reduceMotion || widget.saved) {
      _pulseController.stop();
      _pulseController.value = 0;
    } else if (!_pulseController.isAnimating) {
      unawaited(_pulseController.repeat());
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  DetectedItemOverride _overrideFor(AiScanDetectedItemModel item) =>
      widget.overrides[item.itemId] ??
      DetectedItemOverride(
        included: true,
        count: item.count,
        quantityG: item.estimatedQuantityG,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final langCode = Localizations.localeOf(context).languageCode;

    final activeItem = widget.items.isEmpty
        ? null
        : widget.items.firstWhere(
            (item) => item.itemId == widget.selectedItemId,
            orElse: () => widget.items.first,
          );
    final activeIndex = activeItem == null
        ? -1
        : widget.items.indexOf(activeItem);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(spacing.radiusLg),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;

                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Image.memory(
                      widget.imageBytes,
                      cacheWidth: 960,
                      fit: BoxFit.cover,
                      errorBuilder: (context, _, _) => ColoredBox(
                        color: colors.surfaceElevated,
                        child: Icon(
                          Icons.restaurant_rounded,
                          size: 48,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    // Subtle scrim so white/accent circular pins stay crisp.
                    const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0x33000000),
                              Color(0x00000000),
                              Color(0x44000000),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (widget.saved)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: _TopGlassBadge(
                          color: colors.brandAccent,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: colors.onBrandAccent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l10n.scanSavedBadge,
                                style: typography.caption.copyWith(
                                  color: colors.onBrandAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (widget.confidence != null)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: _TopGlassBadge(
                          color: const Color(0xCC14231B),
                          child: Text(
                            l10n.scanConfidenceBadge(
                              (widget.confidence! * 100).round(),
                            ),
                            style: typography.caption.copyWith(
                              color: widget.isLowConfidence
                                  ? const Color(0xFFFFD166)
                                  : colors.brandAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    if (widget.items.length > 1)
                      Positioned(
                        bottom: 10,
                        left: 10,
                        child: _TopGlassBadge(
                          color: const Color(0xD914231B),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                widget.isPremium
                                    ? Icons.touch_app_rounded
                                    : Icons.lock_outline_rounded,
                                size: 13,
                                color: colors.brandAccent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l10n.scanDetectedItemsBadge(
                                  widget.items.length,
                                ),
                                style: typography.caption.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.items.isNotEmpty && width > 40 && height > 40)
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, _) {
                            final pulse = (_reduceMotion || widget.saved)
                                ? 0.0
                                : math.sin(_pulseController.value * math.pi);
                            return Stack(
                              children: <Widget>[
                                for (var i = 0; i < widget.items.length; i++)
                                  _buildPin(
                                    context: context,
                                    item: widget.items[i],
                                    index: i,
                                    maxWidth: width,
                                    maxHeight: height,
                                    pulse: pulse,
                                    isSelected:
                                        widget.isPremium &&
                                        activeItem?.itemId ==
                                            widget.items[i].itemId,
                                    langCode: langCode,
                                  ),
                                if (widget.isPremium &&
                                    activeItem != null &&
                                    activeIndex >= 0 &&
                                    widget.items.length > 1)
                                  _buildEdgeAwareTooltip(
                                    context: context,
                                    item: activeItem,
                                    index: activeIndex,
                                    maxWidth: width,
                                    maxHeight: height,
                                    langCode: langCode,
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        if (widget.items.length > 1) ...<Widget>[
          SizedBox(height: spacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (var i = 0; i < widget.items.length; i++) ...<Widget>[
                  _buildDishChip(
                    context: context,
                    item: widget.items[i],
                    index: i,
                    isSelected:
                        widget.isPremium &&
                        activeItem?.itemId == widget.items[i].itemId,
                    langCode: langCode,
                  ),
                  if (i < widget.items.length - 1) SizedBox(width: spacing.xs),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPin({
    required BuildContext context,
    required AiScanDetectedItemModel item,
    required int index,
    required double maxWidth,
    required double maxHeight,
    required double pulse,
    required bool isSelected,
    required String langCode,
  }) {
    final colors = context.ghColors;
    final ov = _overrideFor(item);
    const pinSize = 30.0;
    const hitSize = 36.0;
    final pinX = (item.anchorX * maxWidth).clamp(18.0, maxWidth - 18.0);
    final pinY = (item.anchorY * maxHeight).clamp(18.0, maxHeight - 18.0);
    final name = item.displayNameForLocale(langCode);
    final unit = item.unitLabelForLocale(langCode);

    final bgColor = !widget.isPremium
        ? const Color(0xE614231B)
        : !ov.included
        ? const Color(0x99333F38)
        : isSelected
        ? colors.brandAccent
        : colors.brandPrimary;
    final fgColor = !widget.isPremium
        ? colors.brandAccent
        : isSelected
        ? colors.onBrandAccent
        : Colors.white;

    final semanticLabel = widget.isPremium
        ? '${index + 1}. $name, ${ov.count} $unit'
        : '${index + 1}. $name (Premium)';

    return Positioned(
      left: pinX - hitSize / 2,
      top: pinY - hitSize / 2,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: semanticLabel,
        child: GestureDetector(
          key: ValueKey<String>(
            widget.isPremium
                ? 'scan_pin_${widget.cardImageIndex}_${item.itemId}'
                : 'scan_pin_locked_${widget.cardImageIndex}_${item.itemId}',
          ),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!widget.isPremium) {
              widget.onUnlockPremium();
              return;
            }
            unawaited(GreenhouseHaptics.selection(context));
            widget.onSelectItem(item.itemId);
          },
          child: SizedBox(
            width: hitSize,
            height: hitSize,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (isSelected && pulse > 0)
                  Container(
                    width: pinSize + pulse * 10,
                    height: pinSize + pulse * 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.brandAccent.withValues(
                        alpha: 0.34 * (1 - pulse * 0.5),
                      ),
                    ),
                  ),
                Container(
                  width: pinSize,
                  height: pinSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bgColor,
                    border: Border.all(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.85),
                      width: isSelected ? 2.4 : 1.6,
                    ),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: widget.isPremium
                      ? Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: fgColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        )
                      : Icon(Icons.lock_rounded, size: 14, color: fgColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEdgeAwareTooltip({
    required BuildContext context,
    required AiScanDetectedItemModel item,
    required int index,
    required double maxWidth,
    required double maxHeight,
    required String langCode,
  }) {
    final ov = _overrideFor(item);
    final name = item.displayNameForLocale(langCode);
    final unit = item.unitLabelForLocale(langCode);
    final kcal = (item.caloriesPer100g * (ov.quantityG / 100.0)).round();
    final pinX = (item.anchorX * maxWidth).clamp(18.0, maxWidth - 18.0);
    final pinY = (item.anchorY * maxHeight).clamp(18.0, maxHeight - 18.0);

    final tooltipMaxWidth = math.min(220.0, maxWidth - 16.0);
    final left = (pinX - tooltipMaxWidth / 2)
        .clamp(8.0, math.max(8.0, maxWidth - tooltipMaxWidth - 8.0))
        .toDouble();
    final showBelow = pinY < 62;
    final top = showBelow
        ? math.min(maxHeight - 40.0, pinY + 22.0)
        : math.max(8.0, pinY - 46.0);

    return Positioned(
      left: left,
      top: top,
      width: tooltipMaxWidth,
      child: IgnorePointer(
        child: Align(
          alignment: pinX < maxWidth * 0.35
              ? Alignment.centerLeft
              : pinX > maxWidth * 0.65
              ? Alignment.centerRight
              : Alignment.center,
          child: Container(
            key: ValueKey<String>(
              'scan_pin_tooltip_${widget.cardImageIndex}_${item.itemId}',
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xEC14231B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: context.ghColors.brandAccent.withValues(alpha: 0.7),
              ),
            ),
            child: Text(
              '${index + 1}. $name · ${ov.count} $unit · $kcal kcal',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDishChip({
    required BuildContext context,
    required AiScanDetectedItemModel item,
    required int index,
    required bool isSelected,
    required String langCode,
  }) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final ov = _overrideFor(item);
    final name = item.displayNameForLocale(langCode);
    final unit = item.unitLabelForLocale(langCode);
    final label = widget.isPremium
        ? '${index + 1}. $name (${ov.count} $unit)'
        : '${index + 1}. $name';

    return InkWell(
      key: ValueKey<String>(
        'scan_dish_chip_${widget.cardImageIndex}_${item.itemId}',
      ),
      borderRadius: BorderRadius.circular(spacing.radiusPill),
      onTap: () {
        if (!widget.isPremium) {
          widget.onUnlockPremium();
          return;
        }
        unawaited(GreenhouseHaptics.selection(context));
        widget.onSelectItem(item.itemId);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.sm + 2,
          vertical: spacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: isSelected ? colors.brandPrimary : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(spacing.radiusPill),
          border: Border.all(
            color: isSelected ? colors.brandPrimary : colors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (!widget.isPremium) ...<Widget>[
              Icon(Icons.lock_rounded, size: 12, color: colors.textSecondary),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: typography.caption.copyWith(
                color: isSelected
                    ? colors.onBrandPrimary
                    : !ov.included && widget.isPremium
                    ? colors.textSecondary
                    : colors.textPrimary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                decoration: !ov.included && widget.isPremium
                    ? TextDecoration.lineThrough
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopGlassBadge extends StatelessWidget {
  const _TopGlassBadge({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.ghSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(context.ghSpacing.radiusPill),
      ),
      child: child,
    );
  }
}
