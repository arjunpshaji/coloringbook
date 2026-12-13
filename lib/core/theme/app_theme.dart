import 'package:material_ui/material_ui.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';

/// Application theme configured with Fredoka as primary UI font and Inter as secondary.
class AppTheme {
  AppTheme._();

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'Fredoka',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.primaryVariantLight,
      surface: AppColors.surfaceLight,
      error: AppColors.toolRed,
    ),
    scaffoldBackgroundColor: AppColors.backgroundLight,
    dividerColor: AppColors.dividerLight,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: AppColors.textHighEmphasisLight),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: AppColors.textHighEmphasisLight,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textHighEmphasisLight,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.textHighEmphasisLight,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textGrey,
      ),
      labelSmall: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textMediumEmphasisLight,
      ),
    ),
  );
}
