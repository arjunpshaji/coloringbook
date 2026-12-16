import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Curated editorial color palettes paired with Light (Warm Rag) and Dark
/// (Studio Charcoal) surfaces in Dabble — designed without neon/halogen tones.
enum StudioColorTheme {
  mulberryPress(
    id: 'mulberry_press',
    label: 'Mulberry Press',
    subtitle: 'Venetian rose & mineral sage',
    lightPrimary: Color(0xFF9E1946),
    lightPrimaryContainer: Color(0xFFFCE8EE),
    lightOnPrimaryContainer: Color(0xFF670D2C),
    lightSecondary: Color(0xFF2B6E63),
    lightSecondaryContainer: Color(0xFFE1F0EC),
    lightOnSecondaryContainer: Color(0xFF13463E),
    lightTintTop: Color(0xFFFDF9FA),
    darkPrimary: Color(0xFFE8A0B4),
    darkOnPrimary: Color(0xFF4E0A22),
    darkPrimaryContainer: Color(0xFF5C1931),
    darkOnPrimaryContainer: Color(0xFFFCE4EC),
    darkSecondary: Color(0xFF8AC4B9),
    darkOnSecondary: Color(0xFF0A332D),
    darkSecondaryContainer: Color(0xFF1F4E47),
    darkOnSecondaryContainer: Color(0xFFDFF2EE),
  ),
  sunsetRose(
    id: 'sunset_rose',
    label: 'Sunset Rose',
    subtitle: 'Editorial coral & warm amber',
    lightPrimary: Color(0xFFB52B52),
    lightPrimaryContainer: Color(0xFFFDEAEF),
    lightOnPrimaryContainer: Color(0xFF74122F),
    lightSecondary: Color(0xFFA65224),
    lightSecondaryContainer: Color(0xFFFBECE3),
    lightOnSecondaryContainer: Color(0xFF662D0E),
    lightTintTop: Color(0xFFFCFAF9),
    darkPrimary: Color(0xFFEDA8B9),
    darkOnPrimary: Color(0xFF540D22),
    darkPrimaryContainer: Color(0xFF691D33),
    darkOnPrimaryContainer: Color(0xFFFDEAEF),
    darkSecondary: Color(0xFFE4AF8E),
    darkOnSecondary: Color(0xFF472009),
    darkSecondaryContainer: Color(0xFF592C14),
    darkOnSecondaryContainer: Color(0xFFFBECE3),
  ),
  studioJade(
    id: 'studio_jade',
    label: 'Studio Jade',
    subtitle: 'Mineral celadon & sienna',
    lightPrimary: Color(0xFF176159),
    lightPrimaryContainer: Color(0xFFDFF2EF),
    lightOnPrimaryContainer: Color(0xFF0C3D38),
    lightSecondary: Color(0xFF9E4B3B),
    lightSecondaryContainer: Color(0xFFFBEAE6),
    lightOnSecondaryContainer: Color(0xFF68281D),
    lightTintTop: Color(0xFFF7FAF9),
    darkPrimary: Color(0xFF84C8BF),
    darkOnPrimary: Color(0xFF07332E),
    darkPrimaryContainer: Color(0xFF184D47),
    darkOnPrimaryContainer: Color(0xFFDFF2EF),
    darkSecondary: Color(0xFFE0A294),
    darkOnSecondary: Color(0xFF4A1A11),
    darkSecondaryContainer: Color(0xFF5D291E),
    darkOnSecondaryContainer: Color(0xFFFBEAE6),
  ),
  ochreUmber(
    id: 'ochre_umber',
    label: 'Ochre & Umber',
    subtitle: 'Burnt sienna & herbarium',
    lightPrimary: Color(0xFF994D1C),
    lightPrimaryContainer: Color(0xFFFAEBDD),
    lightOnPrimaryContainer: Color(0xFF5E2B0A),
    lightSecondary: Color(0xFF48635A),
    lightSecondaryContainer: Color(0xFFE6EFEA),
    lightOnSecondaryContainer: Color(0xFF263B34),
    lightTintTop: Color(0xFFFCF9F5),
    darkPrimary: Color(0xFFE0AD87),
    darkOnPrimary: Color(0xFF4A2106),
    darkPrimaryContainer: Color(0xFF633112),
    darkOnPrimaryContainer: Color(0xFFFAEBDD),
    darkSecondary: Color(0xFFA5BFB6),
    darkOnSecondary: Color(0xFF192B25),
    darkSecondaryContainer: Color(0xFF2D443D),
    darkOnSecondaryContainer: Color(0xFFE6EFEA),
  ),
  graphiteInk(
    id: 'graphite_ink',
    label: 'Graphite Mono',
    subtitle: 'Quiet charcoal & stone paper',
    lightPrimary: Color(0xFF272529),
    lightPrimaryContainer: Color(0xFFEAE7EB),
    lightOnPrimaryContainer: Color(0xFF1C1A1E),
    lightSecondary: Color(0xFF686058),
    lightSecondaryContainer: Color(0xFFEFECE8),
    lightOnSecondaryContainer: Color(0xFF3B352F),
    lightTintTop: Color(0xFFFAFAFA),
    darkPrimary: Color(0xFFE6E2E8),
    darkOnPrimary: Color(0xFF1B191D),
    darkPrimaryContainer: Color(0xFF38353B),
    darkOnPrimaryContainer: Color(0xFFF4F1F5),
    darkSecondary: Color(0xFFC5BDB4),
    darkOnSecondary: Color(0xFF2D2822),
    darkSecondaryContainer: Color(0xFF423C36),
    darkOnSecondaryContainer: Color(0xFFEFECE8),
  );

  final String id;
  final String label;
  final String subtitle;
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
  final Color darkOnSecondary;
  final Color darkSecondaryContainer;
  final Color darkOnSecondaryContainer;

  const StudioColorTheme({
    required this.id,
    required this.label,
    required this.subtitle,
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
    required this.darkOnSecondary,
    required this.darkSecondaryContainer,
    required this.darkOnSecondaryContainer,
  });

  static StudioColorTheme fromId(String? id) {
    switch (id) {
      case 'indigo_ink':
        return StudioColorTheme.graphiteInk;
      case 'botanical_sage':
        return StudioColorTheme.studioJade;
      case 'terracotta_sun':
        return StudioColorTheme.ochreUmber;
      case 'plum_sketch':
        return StudioColorTheme.sunsetRose;
      default:
        for (final value in StudioColorTheme.values) {
          if (value.id == id) return value;
        }
        return StudioColorTheme.mulberryPress;
    }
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
      screenGradient:
          isDark ? AppColors.darkScreenGradient : AppColors.screenGradient,
      hairlineBorder:
          isDark ? const Color(0xFF353238) : AppColors.outlineVariant,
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
