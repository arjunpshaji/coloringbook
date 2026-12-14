import 'package:material_ui/material_ui.dart';

/// Color tokens for the coloring book application.
class AppColors {
  AppColors._();

  // Brand Primary & Studio Indigo-Plum Surfaces
  static const Color primary = Color(0xFF5B4CE6);
  static const Color primaryVariantLight = Color(0xFF4739C8);
  static const Color primaryLight = Color(0xFFEBE9FD);
  static const Color primaryColorLight = Color(0xFF8C80F3);
  static const Color cardLight = Color(0xFFF3F2FA);
  static const Color gradientTop = Color(0xFFECE9FA);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFF6F5FA);

  // Studio Canvas & Dock Surfaces
  static const Color canvasDeskTop = Color(0xFFEDECF4);
  static const Color canvasDeskBottom = Color(0xFFF7F6FB);
  static const Color canvasDeskGrid = Color(0xFFD9D6E6);
  static const Color dockSurface = Color(0xFFFFFFFF);
  static const Color dockBorder = Color(0xFFE1DFED);
  static const Color controlSurface = Color(0xFFF3F2F8);

  // Neutral & Text Colors (WCAG AA compliant contrast on light surfaces)
  static const Color textHighEmphasisLight = Color(0xFF1A1926);
  static const Color textMediumEmphasisLight = Color(0xFF5A576B);
  static const Color textGrey = Color(0xFF524F63);
  static const Color neutralGray = Color(0xFF6B687B);
  static const Color borderSide = Color(0xFFDCDAE7);
  static const Color controlBorderStrong = Color(0xFF6B687B);
  static const Color dividerLight = Color(0x1F1A1926);
  static const Color onPrimaryLight = Color(0xFF231C5E);
  static const Color onSurfaceLight = Color(0xFF1A1926);

  // Feedback & Tool Accents
  static const Color toolGreen = Color(0xFF169C62);
  static const Color toolRed = Color(0xFFDC3545);
  static const Color toolOrange = Color(0xFFC86D0A);
  static const Color toolBlue = Color(0xFF2563EB);
  static const Color paginationActive = Color(0xFFF5B731);
  static const Color coloringWatermark = Color(0xFF6E6B80);

  static const LinearGradient screenGradient = LinearGradient(
    colors: [gradientTop, backgroundLight],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient canvasDeskGradient = LinearGradient(
    colors: [canvasDeskTop, canvasDeskBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
