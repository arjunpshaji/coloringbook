import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/app_theme.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Shared appearance (Light / Dark) and whole-app accent theme selector used
/// in both the first-launch Theme Picker and Studio Settings.
class StudioThemePickerSection extends ConsumerWidget {
  final bool showLivePreview;

  const StudioThemePickerSection({
    super.key,
    this.showLivePreview = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefsState = ref.watch(studioPreferencesProvider);
    final prefsNotifier = ref.read(studioPreferencesProvider.notifier);
    final isDarkMode = prefsState.darkMode;
    final activePalette = prefsState.colorTheme;
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isAppDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isAppDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLivePreview) ...[
          _LiveMiniPreviewCard(
            palette: activePalette,
            previewDark: isDarkMode,
          ),
          const SizedBox(height: 22),
        ],
        Text(
          'Appearance',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: ext.hairlineBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: _AppearanceOption(
                  label: 'Warm Rag',
                  icon: Icons.wb_sunny_outlined,
                  selected: !isDarkMode,
                  onTap: () {
                    prefsNotifier.triggerHaptic();
                    prefsNotifier.setDarkMode(false);
                  },
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _AppearanceOption(
                  label: 'Studio Charcoal',
                  icon: Icons.nightlight_round,
                  selected: isDarkMode,
                  onTap: () {
                    prefsNotifier.triggerHaptic();
                    prefsNotifier.setDarkMode(true);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Color theme',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Text(
              activePalette.label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 520 ? 3 : 2;
            const spacing = 10.0;
            final tileWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: StudioColorTheme.values.map((theme) {
                final selected = activePalette == theme;
                return SizedBox(
                  width: tileWidth,
                  child: _ColorThemeTile(
                    theme: theme,
                    previewDark: isDarkMode,
                    selected: selected,
                    onTap: () {
                      prefsNotifier.triggerHaptic();
                      prefsNotifier.setColorTheme(theme);
                    },
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AppearanceOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label appearance',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: DabbleMotion.stateChangeDuration,
            curve: DabbleMotion.stateChangeCurve,
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: selected
                  ? Border.all(color: scheme.primary.withValues(alpha: 0.45))
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorThemeTile extends StatelessWidget {
  final StudioColorTheme theme;
  final bool previewDark;
  final bool selected;
  final VoidCallback onTap;

  const _ColorThemeTile({
    required this.theme,
    required this.previewDark,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isAppDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isAppDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    final primaryDot = previewDark ? theme.darkPrimary : theme.lightPrimary;
    final secondaryDot =
        previewDark ? theme.darkSecondary : theme.lightSecondary;
    final wellTint = previewDark
        ? theme.darkPrimaryContainer.withValues(alpha: 0.45)
        : theme.lightPrimaryContainer.withValues(alpha: 0.65);

    return DabblePressScale(
      pressedScale: 0.96,
      child: Semantics(
        button: true,
        selected: selected,
        label: '${theme.label} color theme',
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: AnimatedContainer(
              duration: DabbleMotion.stateChangeDuration,
              curve: DabbleMotion.stateChangeCurve,
              constraints: const BoxConstraints(minHeight: 112),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? scheme.primary : ext.hairlineBorder,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: wellTint,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: SizedBox(
                            width: 44,
                            height: 26,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Positioned(
                                  left: 2,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: primaryDot,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: cardSurface,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 2,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: secondaryDot,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: cardSurface,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: cardSurface, width: 2),
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    theme.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    theme.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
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
}

class _LiveMiniPreviewCard extends StatelessWidget {
  final StudioColorTheme palette;
  final bool previewDark;

  const _LiveMiniPreviewCard({
    required this.palette,
    required this.previewDark,
  });

  @override
  Widget build(BuildContext context) {
    final previewTheme = AppTheme.themeFor(
      palette,
      previewDark ? Brightness.dark : Brightness.light,
    );
    final pScheme = previewTheme.colorScheme;
    final outerBg =
        previewDark ? AppColors.darkBackground : AppColors.surfaceLight;
    final innerSurface =
        previewDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final wellColor =
        previewDark ? AppColors.darkSurfaceContainerLow : AppColors.cardLight;
    final border =
        previewDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: outerBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: innerSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Icon(Icons.palette_rounded, size: 18, color: pScheme.primary),
                const SizedBox(width: 6),
                Text(
                  'Dabble',
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: pScheme.onSurface,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: pScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Nature',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: pScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: innerSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 92,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: wellColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SvgPicture.asset(
                        AppAssets.butterflyPage,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Garden Butterfly',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: pScheme.onSurface,
                            ),
                          ),
                          Text(
                            '${palette.label} · ${previewDark ? 'Dark' : 'Light'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: pScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: pScheme.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Start coloring',
                        style: TextStyle(
                          fontFamily: 'Fredoka',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: pScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: wellColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: pScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.grid_view_rounded,
                              size: 13,
                              color: pScheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Gallery',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.collections_bookmark_outlined,
                        size: 15,
                        color: pScheme.onSurfaceVariant,
                      ),
                      Icon(
                        Icons.tune_rounded,
                        size: 15,
                        color: pScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
