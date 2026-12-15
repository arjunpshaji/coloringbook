import 'package:material_ui/material_ui.dart';

/// Color tokens aligned with the Dabble — Mulberry Press design system.
class AppColors {
  AppColors._();

  // Brand Primary (Mulberry Crimson) & Secondary (Studio Jade)
  static const Color primary = Color(0xFF9E1946);
  static const Color primaryVariantLight = Color(0xFFBE185D);
  static const Color primaryLight = Color(0xFFFFE4EE);
  static const Color primaryColorLight = Color(0xFFF472B6);
  static const Color secondary = Color(0xFF0F766E);
  static const Color secondaryContainer = Color(0xFFCCFBF1);
  static const Color onSecondaryContainer = Color(0xFF115E59);
  static const Color tertiary = Color(0xFFB45309);
  static const Color tertiaryContainer = Color(0xFFFEF3C7);
  static const Color onTertiaryContainer = Color(0xFF78350F);

  // Light Rag Paper Surfaces & Hairline Borders
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color backgroundLight = Color(0xFFFAF8F7);
  static const Color gradientTop = Color(0xFFFDF8FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFF4F1F2);
  static const Color surfaceContainer = Color(0xFFEDE9EA);
  static const Color surfaceContainerHigh = Color(0xFFE6E1E3);
  static const Color surfaceContainerHighest = Color(0xFFDFD9DC);
  static const Color surfaceVariant = Color(0xFFFCE7F3);

  // Studio Canvas & Dock Surfaces
  static const Color canvasDeskTop = Color(0xFFF4F1F2);
  static const Color canvasDeskBottom = Color(0xFFFAF8F7);
  static const Color canvasDeskGrid = Color(0xFFE4DDE0);
  static const Color dockSurface = Color(0xFFFFFFFF);
  static const Color dockBorder = Color(0xFFE4DDE0);
  static const Color controlSurface = Color(0xFFF4F1F2);

  // Paper Grain Surface Options
  static const Color paperWarmRag = Color(0xFFFDF8FA);
  static const Color paperColdPress = Color(0xFFF4F6F8);
  static const Color paperBristol = Color(0xFFFFFFFF);

  // Neutral & Text Colors (WCAG AA compliant on light paper surfaces)
  static const Color textHighEmphasisLight = Color(0xFF18181B);
  static const Color textMediumEmphasisLight = Color(0xFF52525B);
  static const Color textGrey = Color(0xFF52525B);
  static const Color neutralGray = Color(0xFF71717A);
  static const Color borderSide = Color(0xFFE4DDE0);
  static const Color outlineVariant = Color(0xFFE4DDE0);
  static const Color controlBorderStrong = Color(0xFF71717A);
  static const Color dividerLight = Color(0xFFE4DDE0);
  static const Color onPrimaryLight = Color(0xFF670024);
  static const Color onSurfaceLight = Color(0xFF18181B);

  // Dark Studio Tokens
  static const Color darkBackground = Color(0xFF141315);
  static const Color darkSurface = Color(0xFF141315);
  static const Color darkSurfaceContainerLow = Color(0xFF1C1B1D);
  static const Color darkSurfaceContainer = Color(0xFF201F21);
  static const Color darkSurfaceContainerHigh = Color(0xFF2B292B);
  static const Color darkPrimary = Color(0xFFFFB2BD);
  static const Color darkOnPrimary = Color(0xFF670024);
  static const Color darkPrimaryContainer = Color(0xFF881337);
  static const Color darkSecondary = Color(0xFF6BD8CB);
  static const Color darkSecondaryContainer = Color(0xFF29A195);
  static const Color darkOnSurface = Color(0xFFE6E1E3);
  static const Color darkOnSurfaceVariant = Color(0xFFDEBFC2);
  static const Color darkOutlineVariant = Color(0xFF574144);

  // Feedback & Tool Accents
  static const Color toolGreen = Color(0xFF0F766E);
  static const Color toolRed = Color(0xFFBA1A1A);
  static const Color toolOrange = Color(0xFFB45309);
  static const Color toolBlue = Color(0xFF2563EB);
  static const Color paginationActive = Color(0xFF9E1946);
  static const Color coloringWatermark = Color(0xFF71717A);

  static const LinearGradient screenGradient = LinearGradient(
    colors: [gradientTop, backgroundLight],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient darkScreenGradient = LinearGradient(
    colors: [darkBackground, darkSurfaceContainerLow],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient canvasDeskGradient = LinearGradient(
    colors: [canvasDeskTop, canvasDeskBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
