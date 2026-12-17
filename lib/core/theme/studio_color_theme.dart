import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Curated editorial color palettes inspired by top mindful art-studio apps
/// (Lake, Pigment, Zen Color), paired cleanly with Warm Linen & Zen Charcoal.
enum StudioColorTheme {
  mulberryPress(
    id: 'mulberry_press',
    label: 'Mulberry Press',
    subtitle: 'Venetian rose & celadon',
    lightPrimary: Color(0xFF962247),
    lightPrimaryContainer: Color(0xFFFAE8EE),
    lightOnPrimaryContainer: Color(0xFF620F2B),
    lightSecondary: Color(0xFF2E6B62),
    lightSecondaryContainer: Color(0xFFE1EFEA),
    lightOnSecondaryContainer: Color(0xFF14423C),
    lightTintTop: Color(0xFFFCFAF8),
    darkPrimary: Color(0xFFE8A0B4),
    darkOnPrimary: Color(0xFF4E0A22),
    darkPrimaryContainer: Color(0xFF581A2E),
    darkOnPrimaryContainer: Color(0xFFFAE8EE),
    darkSecondary: Color(0xFF8EC5BA),
    darkOnSecondary: Color(0xFF0A332D),
    darkSecondaryContainer: Color(0xFF1F4B45),
    darkOnSecondaryContainer: Color(0xFFE1EFEA),
  ),
  studioJade(
    id: 'studio_jade',
    label: 'Zen Sage',
    subtitle: 'Eucalyptus & warm clay',
    lightPrimary: Color(0xFF23645A),
    lightPrimaryContainer: Color(0xFFE0F0EC),
    lightOnPrimaryContainer: Color(0xFF113C35),
    lightSecondary: Color(0xFF9E5340),
    lightSecondaryContainer: Color(0xFFF9EAE5),
    lightOnSecondaryContainer: Color(0xFF632B1E),
    lightTintTop: Color(0xFFF8FAF8),
    darkPrimary: Color(0xFF8CC7BC),
    darkOnPrimary: Color(0xFF0A322C),
    darkPrimaryContainer: Color(0xFF1B4A42),
    darkOnPrimaryContainer: Color(0xFFE0F0EC),
    darkSecondary: Color(0xFFDFA496),
    darkOnSecondary: Color(0xFF471C12),
    darkSecondaryContainer: Color(0xFF592A1F),
    darkOnSecondaryContainer: Color(0xFFF9EAE5),
  ),
  nordicSlate(
    id: 'nordic_slate',
    label: 'Nordic Slate',
    subtitle: 'Dusty fjord & raw birch',
    lightPrimary: Color(0xFF425E76),
    lightPrimaryContainer: Color(0xFFE5EDF4),
    lightOnPrimaryContainer: Color(0xFF203547),
    lightSecondary: Color(0xFF9A6146),
    lightSecondaryContainer: Color(0xFFF8ECE5),
    lightOnSecondaryContainer: Color(0xFF5D3420),
    lightTintTop: Color(0xFFF8F9FA),
    darkPrimary: Color(0xFF9FBCD6),
    darkOnPrimary: Color(0xFF162B3D),
    darkPrimaryContainer: Color(0xFF293E51),
    darkOnPrimaryContainer: Color(0xFFE5EDF4),
    darkSecondary: Color(0xFFD9AA91),
    darkOnSecondary: Color(0xFF422110),
    darkSecondaryContainer: Color(0xFF543322),
    darkOnSecondaryContainer: Color(0xFFF8ECE5),
  ),
  sunsetRose(
    id: 'sunset_rose',
    label: 'Sunset Rose',
    subtitle: 'Editorial rose & warm amber',
    lightPrimary: Color(0xFFB82962),
    lightPrimaryContainer: Color(0xFFFDE9F0),
    lightOnPrimaryContainer: Color(0xFF6E1138),
    lightSecondary: Color(0xFFC05825),
    lightSecondaryContainer: Color(0xFFFCECE2),
    lightOnSecondaryContainer: Color(0xFF63290B),
    lightTintTop: Color(0xFFFCFAFA),
    darkPrimary: Color(0xFFEEA1BF),
    darkOnPrimary: Color(0xFF520A28),
    darkPrimaryContainer: Color(0xFF631B39),
    darkOnPrimaryContainer: Color(0xFFFDE9F0),
    darkSecondary: Color(0xFFE7AE89),
    darkOnSecondary: Color(0xFF471E08),
    darkSecondaryContainer: Color(0xFF582C14),
    darkOnSecondaryContainer: Color(0xFFFCECE2),
  ),
  ochreUmber(
    id: 'ochre_umber',
    label: 'Ochre & Umber',
    subtitle: 'Sunlit clay & herbarium',
    lightPrimary: Color(0xFF944D21),
    lightPrimaryContainer: Color(0xFFF9ECE0),
    lightOnPrimaryContainer: Color(0xFF5A2A0D),
    lightSecondary: Color(0xFF4B665A),
    lightSecondaryContainer: Color(0xFFE6EFEA),
    lightOnSecondaryContainer: Color(0xFF263B32),
    lightTintTop: Color(0xFFFCF9F4),
    darkPrimary: Color(0xFFDDAE8A),
    darkOnPrimary: Color(0xFF482108),
    darkPrimaryContainer: Color(0xFF5E3216),
    darkOnPrimaryContainer: Color(0xFFF9ECE0),
    darkSecondary: Color(0xFFA7C1B5),
    darkOnSecondary: Color(0xFF192B23),
    darkSecondaryContainer: Color(0xFF2C4339),
    darkOnSecondaryContainer: Color(0xFFE6EFEA),
  ),
  graphiteInk(
    id: 'graphite_ink',
    label: 'Graphite Mono',
    subtitle: 'Gallery ink & stone linen',
    lightPrimary: Color(0xFF282A2F),
    lightPrimaryContainer: Color(0xFFE9EAED),
    lightOnPrimaryContainer: Color(0xFF1A1B1F),
    lightSecondary: Color(0xFF6B6258),
    lightSecondaryContainer: Color(0xFFEFECE7),
    lightOnSecondaryContainer: Color(0xFF3C352E),
    lightTintTop: Color(0xFFFAFAFA),
    darkPrimary: Color(0xFFE3E4E8),
    darkOnPrimary: Color(0xFF191B1F),
    darkPrimaryContainer: Color(0xFF32353C),
    darkOnPrimaryContainer: Color(0xFFF1F2F4),
    darkSecondary: Color(0xFFC5BDB3),
    darkOnSecondary: Color(0xFF2D2822),
    darkSecondaryContainer: Color(0xFF3F3A34),
    darkOnSecondaryContainer: Color(0xFFEFECE7),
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
        return StudioColorTheme.nordicSlate;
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
      final topTint = Color.lerp(
        AppColors.darkBackground,
        darkPrimary,
        0.055,
      )!;
      return LinearGradient(
        colors: [topTint, AppColors.darkBackground],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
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
