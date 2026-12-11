import 'package:material_ui/material_ui.dart';

/// Color tokens for the coloring book application.
class AppColors {
  AppColors._();

  // Brand Primary & Lavender Surfaces
  static const Color primary = Color(0xFF7A1FA0);
  static const Color primaryVariantLight = Color(0xFF8B5FBF);
  static const Color primaryLight = Color(0xFFE6D7F0);
  static const Color primaryColorLight = Color(0xFFAA70CC);
  static const Color cardLight = Color(0xFFF8F5FA);
  static const Color gradientTop = Color(0xFFF1E0F8);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFFFFFFF);

  // Neutral & Text Colors
  static const Color textHighEmphasisLight = Color(0xDE2D2D2D);
  static const Color textMediumEmphasisLight = Color(0x99757575);
  static const Color textGrey = Color(0xFF726E6E);
  static const Color neutralGray = Color(0xFF757575);
  static const Color borderSide = Color(0xFFDCD9D9);
  static const Color dividerLight = Color(0x1F757575);
  static const Color onPrimaryLight = Color(0xFF4A2C5A);
  static const Color onSurfaceLight = Color(0xFF2D2D2D);

  // Feedback & Tool Accents
  static const Color toolGreen = Color(0xFF4CAF50);
  static const Color toolRed = Color(0xFFE53935);
  static const Color toolOrange = Color(0xFFFF9800);
  static const Color toolBlue = Color(0xFF1E88E5);
  static const Color paginationActive = Color(0xFFFDBA12);
  static const Color coloringWatermark = Color(0xFF888888);

  static const LinearGradient screenGradient = LinearGradient(
    colors: [gradientTop, white],
    begin: Alignment.topCenter,
    end: Alignment.center,
  );
}
