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

  // Light Warm Linen Paper Surfaces & Hairline Borders
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color backgroundLight = Color(0xFFFAF8F5);
  static const Color gradientTop = Color(0xFFFCFBF8);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFF3F0EA);
  static const Color surfaceContainer = Color(0xFFECE8E1);
  static const Color surfaceContainerHigh = Color(0xFFE5E0D8);
  static const Color surfaceContainerHighest = Color(0xFFDCD6CD);
  static const Color surfaceVariant = Color(0xFFF6EDF0);

  // Studio Canvas & Dock Surfaces
  static const Color canvasDeskTop = Color(0xFFF3F0EA);
  static const Color canvasDeskBottom = Color(0xFFFAF8F5);
  static const Color canvasDeskGrid = Color(0xFFE6E1DA);
  static const Color dockSurface = Color(0xFFFFFFFF);
  static const Color dockBorder = Color(0xFFE6E1DA);
  static const Color controlSurface = Color(0xFFF3F0EA);

  // Paper Grain Surface Options
  static const Color paperWarmRag = Color(0xFFFAF7F2);
  static const Color paperColdPress = Color(0xFFF3F5F7);
  static const Color paperBristol = Color(0xFFFFFFFF);

  // Neutral & Text Colors (WCAG AA compliant on light paper surfaces)
  static const Color textHighEmphasisLight = Color(0xFF1A1B1E);
  static const Color textMediumEmphasisLight = Color(0xFF53565E);
  static const Color textGrey = Color(0xFF53565E);
  static const Color neutralGray = Color(0xFF70737B);
  static const Color borderSide = Color(0xFFE6E1DA);
  static const Color outlineVariant = Color(0xFFE6E1DA);
  static const Color controlBorderStrong = Color(0xFF70737B);
  static const Color dividerLight = Color(0xFFE6E1DA);
  static const Color onPrimaryLight = Color(0xFF670024);
  static const Color onSurfaceLight = Color(0xFF1A1B1E);

  // Dark Zen Charcoal Tokens (neutral slate charcoal, gentle on eyes)
  static const Color darkBackground = Color(0xFF141518);
  static const Color darkSurface = Color(0xFF141518);
  static const Color darkSurfaceContainerLow = Color(0xFF1A1C20);
  static const Color darkSurfaceContainer = Color(0xFF1F2126);
  static const Color darkSurfaceContainerHigh = Color(0xFF282B32);
  static const Color darkPrimary = Color(0xFFE8A0B4);
  static const Color darkOnPrimary = Color(0xFF4E0A22);
  static const Color darkPrimaryContainer = Color(0xFF5C1931);
  static const Color darkSecondary = Color(0xFF8AC4B9);
  static const Color darkSecondaryContainer = Color(0xFF1F4E47);
  static const Color darkOnSurface = Color(0xFFEAE7E1);
  static const Color darkOnSurfaceVariant = Color(0xFFC2BFC6);
  static const Color darkOutlineVariant = Color(0xFF2F323A);

  // Feedback & Tool Accents
  static const Color toolGreen = Color(0xFF0F766E);
  static const Color toolRed = Color(0xFFBA1A1A);
  static const Color toolOrange = Color(0xFFB45309);
  static const Color toolBlue = Color(0xFF425E76);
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
