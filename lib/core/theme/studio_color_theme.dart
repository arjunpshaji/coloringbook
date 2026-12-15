import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Curated accent palettes paired with Warm Rag (light) and Studio Charcoal (dark)
/// surfaces in Dabble.
enum StudioColorTheme {
  mulberryPress(
    id: 'mulberry_press',
    label: 'Mulberry Press',
    lightPrimary: Color(0xFF9E1946),
    lightPrimaryContainer: Color(0xFFFFE4EE),
    lightOnPrimaryContainer: Color(0xFF670024),
    lightSecondary: Color(0xFF0F766E),
    lightSecondaryContainer: Color(0xFFCCFBF1),
    lightOnSecondaryContainer: Color(0xFF115E59),
    lightTintTop: Color(0xFFFDF8FA),
    darkPrimary: Color(0xFFFFB2BD),
    darkOnPrimary: Color(0xFF670024),
    darkPrimaryContainer: Color(0xFF881337),
    darkOnPrimaryContainer: Color(0xFFFFE4EE),
    darkSecondary: Color(0xFF6BD8CB),
    darkSecondaryContainer: Color(0xFF29A195),
    darkOnSecondaryContainer: Color(0xFF001D1A),
  ),
  studioJade(
    id: 'studio_jade',
    label: 'Studio Jade',
    lightPrimary: Color(0xFF0F766E),
    lightPrimaryContainer: Color(0xFFCCFBF1),
    lightOnPrimaryContainer: Color(0xFF115E59),
    lightSecondary: Color(0xFF9E1946),
    lightSecondaryContainer: Color(0xFFFFE4EE),
    lightOnSecondaryContainer: Color(0xFF670024),
    lightTintTop: Color(0xFFF5FBF9),
    darkPrimary: Color(0xFF6BD8CB),
    darkOnPrimary: Color(0xFF003732),
    darkPrimaryContainer: Color(0xFF115E59),
    darkOnPrimaryContainer: Color(0xFFCCFBF1),
    darkSecondary: Color(0xFFFFB2BD),
    darkSecondaryContainer: Color(0xFF881337),
    darkOnSecondaryContainer: Color(0xFFFFE4EE),
  ),
  indigoInk(
    id: 'indigo_ink',
    label: 'Indigo Ink',
    lightPrimary: Color(0xFF3949AB),
    lightPrimaryContainer: Color(0xFFE8EAF6),
    lightOnPrimaryContainer: Color(0xFF1A237E),
    lightSecondary: Color(0xFF00897B),
    lightSecondaryContainer: Color(0xFFE0F2F1),
    lightOnSecondaryContainer: Color(0xFF004D40),
    lightTintTop: Color(0xFFF7F8FC),
    darkPrimary: Color(0xFFBEC2FF),
    darkOnPrimary: Color(0xFF000BA6),
    darkPrimaryContainer: Color(0xFF283593),
    darkOnPrimaryContainer: Color(0xFFE8EAF6),
    darkSecondary: Color(0xFF80CBC4),
    darkSecondaryContainer: Color(0xFF00695C),
    darkOnSecondaryContainer: Color(0xFFE0F2F1),
  ),
  terracottaSun(
    id: 'terracotta_sun',
    label: 'Terracotta Sun',
    lightPrimary: Color(0xFFB45309),
    lightPrimaryContainer: Color(0xFFFEF3C7),
    lightOnPrimaryContainer: Color(0xFF78350F),
    lightSecondary: Color(0xFF0F766E),
    lightSecondaryContainer: Color(0xFFCCFBF1),
    lightOnSecondaryContainer: Color(0xFF115E59),
    lightTintTop: Color(0xFFFDF9F4),
    darkPrimary: Color(0xFFFCD34D),
    darkOnPrimary: Color(0xFF451A03),
    darkPrimaryContainer: Color(0xFF92400E),
    darkOnPrimaryContainer: Color(0xFFFEF3C7),
    darkSecondary: Color(0xFF6BD8CB),
    darkSecondaryContainer: Color(0xFF29A195),
    darkOnSecondaryContainer: Color(0xFF001D1A),
  ),
  plumSketch(
    id: 'plum_sketch',
    label: 'Plum Sketch',
    lightPrimary: Color(0xFF7A1FA0),
    lightPrimaryContainer: Color(0xFFF3E5F5),
    lightOnPrimaryContainer: Color(0xFF4A148C),
    lightSecondary: Color(0xFFD81B60),
    lightSecondaryContainer: Color(0xFFFCE4EC),
    lightOnSecondaryContainer: Color(0xFF880E4F),
    lightTintTop: Color(0xFFFAF6FC),
    darkPrimary: Color(0xFFE1BEE7),
    darkOnPrimary: Color(0xFF4A0072),
    darkPrimaryContainer: Color(0xFF6A1B9A),
    darkOnPrimaryContainer: Color(0xFFF3E5F5),
    darkSecondary: Color(0xFFF48FB1),
    darkSecondaryContainer: Color(0xFFAD1457),
    darkOnSecondaryContainer: Color(0xFFFCE4EC),
  );

  final String id;
  final String label;
  final Color lightPrimary;
  final Color lightPrimaryContainer;
  final Color lightOnPrimaryContainer;
  final Color lightSecondary;
  final Color lightSecondaryContainer;
  final Color lightOnSecondaryContainer;
  final Color lightTintTop;
  final Color darkPrimary;
  final Color darkOnPrimary;
  final Color darkPrimaryContainer;
  final Color darkOnPrimaryContainer;
  final Color darkSecondary;
  final Color darkSecondaryContainer;
  final Color darkOnSecondaryContainer;

  const StudioColorTheme({
    required this.id,
    required this.label,
    required this.lightPrimary,
    required this.lightPrimaryContainer,
    required this.lightOnPrimaryContainer,
    required this.lightSecondary,
    required this.lightSecondaryContainer,
    required this.lightOnSecondaryContainer,
    required this.lightTintTop,
    required this.darkPrimary,
    required this.darkOnPrimary,
    required this.darkPrimaryContainer,
    required this.darkOnPrimaryContainer,
    required this.darkSecondary,
    required this.darkSecondaryContainer,
    required this.darkOnSecondaryContainer,
  });

  static StudioColorTheme fromId(String? id) {
    for (final value in StudioColorTheme.values) {
      if (value.id == id) return value;
    }
    return StudioColorTheme.mulberryPress;
  }

  LinearGradient screenGradientFor(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return AppColors.darkScreenGradient;
    }
    return LinearGradient(
      colors: [lightTintTop, AppColors.backgroundLight],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
  }
}

/// Custom theme extension providing screen paper gradients and hairline borders
/// matched to the active [StudioColorTheme] and [Brightness].
class DabbleThemeExtension extends ThemeExtension<DabbleThemeExtension> {
  final StudioColorTheme colorTheme;
  final LinearGradient screenGradient;
  final Color hairlineBorder;
  final Color cardWellSurface;

  const DabbleThemeExtension({
    required this.colorTheme,
    required this.screenGradient,
    required this.hairlineBorder,
    required this.cardWellSurface,
  });

  static DabbleThemeExtension of(BuildContext context) {
    final ext = Theme.of(context).extension<DabbleThemeExtension>();
    if (ext != null) return ext;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DabbleThemeExtension(
      colorTheme: StudioColorTheme.mulberryPress,
      screenGradient: isDark
          ? AppColors.darkScreenGradient
          : AppColors.screenGradient,
      hairlineBorder:
          isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant,
      cardWellSurface:
          isDark ? AppColors.darkSurfaceContainerLow : AppColors.cardLight,
    );
  }

  @override
  DabbleThemeExtension copyWith({
    StudioColorTheme? colorTheme,
    LinearGradient? screenGradient,
    Color? hairlineBorder,
    Color? cardWellSurface,
  }) {
    return DabbleThemeExtension(
      colorTheme: colorTheme ?? this.colorTheme,
      screenGradient: screenGradient ?? this.screenGradient,
      hairlineBorder: hairlineBorder ?? this.hairlineBorder,
      cardWellSurface: cardWellSurface ?? this.cardWellSurface,
    );
  }

  @override
  DabbleThemeExtension lerp(
    covariant ThemeExtension<DabbleThemeExtension>? other,
    double t,
  ) {
    if (other is! DabbleThemeExtension) return this;
    return DabbleThemeExtension(
      colorTheme: t < 0.5 ? colorTheme : other.colorTheme,
      screenGradient:
          LinearGradient.lerp(screenGradient, other.screenGradient, t) ??
              screenGradient,
      hairlineBorder:
          Color.lerp(hairlineBorder, other.hairlineBorder, t) ?? hairlineBorder,
      cardWellSurface: Color.lerp(cardWellSurface, other.cardWellSurface, t) ??
          cardWellSurface,
    );
  }
}
