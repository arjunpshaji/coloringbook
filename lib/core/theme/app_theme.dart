import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Application themes implementing the Dabble — Mulberry Press design system
/// with customizable accent palettes paired with Light (Warm Rag) and Dark
/// (Studio Charcoal) modes.
class AppTheme {
  AppTheme._();

  static const TextStyle monoLabelStyle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData get lightTheme =>
      themeFor(StudioColorTheme.mulberryPress, Brightness.light);

  static ThemeData get darkTheme =>
      themeFor(StudioColorTheme.mulberryPress, Brightness.dark);

  static ThemeData themeFor(
    StudioColorTheme palette,
    Brightness brightness,
  ) {
    if (brightness == Brightness.dark) {
      return _buildDarkTheme(palette);
    }
    return _buildLightTheme(palette);
  }

  static ThemeData _buildLightTheme(StudioColorTheme palette) {
    final colorScheme = ColorScheme.light(
      primary: palette.lightPrimary,
      onPrimary: AppColors.white,
      primaryContainer: palette.lightPrimaryContainer,
      onPrimaryContainer: palette.lightOnPrimaryContainer,
      secondary: palette.lightSecondary,
      onSecondary: AppColors.white,
      secondaryContainer: palette.lightSecondaryContainer,
      onSecondaryContainer: palette.lightOnSecondaryContainer,
      tertiary: AppColors.tertiary,
      onTertiary: AppColors.white,
      tertiaryContainer: AppColors.tertiaryContainer,
      onTertiaryContainer: AppColors.onTertiaryContainer,
      error: AppColors.toolRed,
      onError: AppColors.white,
      surface: AppColors.surfaceLight,
      onSurface: AppColors.textHighEmphasisLight,
      onSurfaceVariant: AppColors.textMediumEmphasisLight,
      outline: AppColors.neutralGray,
      outlineVariant: AppColors.outlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Fredoka',
      colorScheme: colorScheme,
      extensions: [
        DabbleThemeExtension(
          colorTheme: palette,
          screenGradient: palette.screenGradientFor(Brightness.light),
          hairlineBorder: AppColors.outlineVariant,
          cardWellSurface: AppColors.cardLight,
        ),
      ],
      scaffoldBackgroundColor: AppColors.backgroundLight,
      dividerColor: AppColors.outlineVariant,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.textHighEmphasisLight),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: palette.lightPrimary,
          foregroundColor: AppColors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textHighEmphasisLight,
          backgroundColor: AppColors.surfaceLight,
          side: const BorderSide(color: AppColors.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.lightPrimary,
          textStyle: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.lightPrimary, width: 1.5),
        ),
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 30,
          fontWeight: FontWeight.w700,
          height: 1.2,
          letterSpacing: -0.25,
          color: AppColors.textHighEmphasisLight,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.25,
          letterSpacing: -0.2,
          color: AppColors.textHighEmphasisLight,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          height: 1.3,
          color: AppColors.textHighEmphasisLight,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: AppColors.textHighEmphasisLight,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: AppColors.textHighEmphasisLight,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.45,
          color: AppColors.textMediumEmphasisLight,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.35,
          color: AppColors.textMediumEmphasisLight,
        ),
        labelLarge: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textHighEmphasisLight,
        ),
        labelMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textMediumEmphasisLight,
        ),
        labelSmall: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.textMediumEmphasisLight,
        ),
      ),
    );
  }

  static ThemeData _buildDarkTheme(StudioColorTheme palette) {
    final colorScheme = ColorScheme.dark(
      primary: palette.darkPrimary,
      onPrimary: palette.darkOnPrimary,
      primaryContainer: palette.darkPrimaryContainer,
      onPrimaryContainer: palette.darkOnPrimaryContainer,
      secondary: palette.darkSecondary,
      onSecondary: palette.darkOnSecondary,
      secondaryContainer: palette.darkSecondaryContainer,
      onSecondaryContainer: palette.darkOnSecondaryContainer,
      error: const Color(0xFFFFB4AB),
      onError: const Color(0xFF690005),
      surface: AppColors.darkSurfaceContainer,
      onSurface: AppColors.darkOnSurface,
      onSurfaceVariant: AppColors.darkOnSurfaceVariant,
      outline: const Color(0xFF8C8F98),
      outlineVariant: AppColors.darkOutlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Fredoka',
      colorScheme: colorScheme,
      extensions: [
        DabbleThemeExtension(
          colorTheme: palette,
          screenGradient: palette.screenGradientFor(Brightness.dark),
          hairlineBorder: AppColors.darkOutlineVariant,
          cardWellSurface: AppColors.darkSurfaceContainerLow,
        ),
      ],
      scaffoldBackgroundColor: AppColors.darkBackground,
      dividerColor: AppColors.darkOutlineVariant,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.darkOnSurface),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.darkOutlineVariant),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: palette.darkPrimary,
          foregroundColor: palette.darkOnPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkOnSurface,
          backgroundColor: AppColors.darkSurfaceContainerLow,
          side: const BorderSide(color: AppColors.darkOutlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.darkPrimary,
          textStyle: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkOutlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkOutlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.darkPrimary, width: 1.5),
        ),
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 30,
          fontWeight: FontWeight.w700,
          height: 1.2,
          letterSpacing: -0.25,
          color: AppColors.darkOnSurface,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.25,
          letterSpacing: -0.2,
          color: AppColors.darkOnSurface,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          height: 1.3,
          color: AppColors.darkOnSurface,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: AppColors.darkOnSurface,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: AppColors.darkOnSurface,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.45,
          color: AppColors.darkOnSurfaceVariant,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.35,
          color: AppColors.darkOnSurfaceVariant,
        ),
        labelLarge: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.darkOnSurface,
        ),
        labelMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.darkOnSurfaceVariant,
        ),
        labelSmall: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.darkOnSurfaceVariant,
        ),
      ),
    );
  }
}
