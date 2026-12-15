import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Tactile pill filter chip aligned with the Dabble — Mulberry Press design system.
class TagChipWidget extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const TagChipWidget({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselectedBg =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final borderColor = isSelected
        ? scheme.primary
        : (isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant);

    return DabblePressScale(
      pressedScale: 0.95,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '$label filter',
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () {
              HapticFeedback.lightImpact();
              onTap();
            },
            child: AnimatedContainer(
              duration: DabbleMotion.stateChangeDuration,
              curve: DabbleMotion.stateChangeCurve,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? scheme.primary : unselectedBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: isSelected ? scheme.onPrimary : scheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
