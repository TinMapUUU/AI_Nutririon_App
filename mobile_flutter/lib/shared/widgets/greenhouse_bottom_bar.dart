import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../motion/reduced_motion.dart';

class GreenhouseNavItem {
  const GreenhouseNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.isPrimaryAction = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isPrimaryAction;
}

/// 5-tab Greenhouse bottom navigation shell bar (`Home / Diary / Scan / Garden / Profile`).
///
/// Dynamically reserves `MediaQuery.viewPaddingOf(context).bottom` so it never
/// overlaps Android 3-button navigation bars (`BUG-2026-058` / `BUG-2026-059`).
class GreenhouseBottomBar extends StatelessWidget {
  const GreenhouseBottomBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  static const double baseContentHeight = 64;

  final List<GreenhouseNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final motion = context.ghMotion;
    final reduceMotion = context.shouldReduceMotion;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: spacing.sm,
          right: spacing.sm,
          top: spacing.xs,
          bottom: bottomInset + spacing.xs,
        ),
        child: SizedBox(
          height: baseContentHeight,
          child: MediaQuery(
            // Clamp extreme font scale inside narrow bottom tabs so labels stay readable.
            data: MediaQuery.of(context).copyWith(
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(minScaleFactor: 0.85, maxScaleFactor: 1.15),
            ),
            child: Row(
              children: List<Widget>.generate(items.length, (index) {
                final item = items[index];
                final selected = index == currentIndex;

                if (item.isPrimaryAction) {
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: item.label,
                      child: InkWell(
                        key: ValueKey<String>('nav_tab_$index'),
                        borderRadius: BorderRadius.circular(spacing.radiusPill),
                        onTap: () => onTap(index),
                        child: Center(
                          child: AnimatedContainer(
                            duration: motion.resolve(
                              motion.fast,
                              reduceMotion: reduceMotion,
                            ),
                            curve: motion.standardCurve,
                            height: 48,
                            padding: EdgeInsets.symmetric(
                              horizontal: spacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: colors.brandPrimary,
                              borderRadius: BorderRadius.circular(
                                spacing.radiusPill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  selected ? item.activeIcon : item.icon,
                                  size: 20,
                                  color: colors.onBrandPrimary,
                                ),
                                SizedBox(width: spacing.xs),
                                Flexible(
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: typography.label.copyWith(
                                      color: colors.onBrandPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final tint = selected
                    ? colors.brandPrimary
                    : colors.textSecondary;

                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: item.label,
                    child: InkWell(
                      key: ValueKey<String>('nav_tab_$index'),
                      borderRadius: BorderRadius.circular(spacing.radiusMd),
                      onTap: () => onTap(index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            selected ? item.activeIcon : item.icon,
                            size: 22,
                            color: tint,
                          ),
                          SizedBox(height: spacing.xs),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.caption.copyWith(
                              color: tint,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
