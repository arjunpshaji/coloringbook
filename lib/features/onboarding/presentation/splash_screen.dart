import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:coloring_book_app/features/auth/presentation/sign_in_screen.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/onboarding/presentation/theme_picker_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// First-install Splash & Welcome screen styled after Stitch's
/// "Dabble — Splash & Welcome" design.
class DabbleSplashScreen extends StatefulWidget {
  final StudioPreferences studioPreferences;
  final AuthRepository authRepository;
  final VoidCallback onOnboardingComplete;

  const DabbleSplashScreen({
    super.key,
    required this.studioPreferences,
    required this.authRepository,
    required this.onOnboardingComplete,
  });

  @override
  State<DabbleSplashScreen> createState() => _DabbleSplashScreenState();
}

class _DabbleSplashScreenState extends State<DabbleSplashScreen> {
  bool _continuingAsGuest = false;

  void _openThemePicker({bool replaceCurrent = false}) {
    final route = DabbleMotion.route<void>(
      (_) => ThemePickerScreen(
        studioPreferences: widget.studioPreferences,
        isOnboardingStep: true,
        onComplete: () {
          if (mounted) {
            Navigator.of(context).popUntil((r) => r.isFirst);
          }
          widget.onOnboardingComplete();
        },
      ),
    );
    if (replaceCurrent) {
      Navigator.pushReplacement(context, route);
    } else {
      Navigator.push(context, route);
    }
  }

  void _openSignIn() {
    widget.studioPreferences.triggerHaptic();
    Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => SignInScreen(
          authRepository: widget.authRepository,
          studioPreferences: widget.studioPreferences,
          onAuthenticated: () => _openThemePicker(replaceCurrent: true),
        ),
      ),
    );
  }

  Future<void> _continueAsGuest() async {
    if (_continuingAsGuest) return;
    setState(() => _continuingAsGuest = true);
    widget.studioPreferences.triggerHaptic();
    try {
      await widget.authRepository.signInAsGuest();
    } catch (_) {
      // Guest onboarding may always proceed offline locally.
    } finally {
      if (mounted) setState(() => _continuingAsGuest = false);
    }
    if (!mounted) return;
    _openThemePicker();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    return Container(
      decoration: BoxDecoration(gradient: ext.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    DabbleFadeSlideIn(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cardSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: ext.hairlineBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: scheme.secondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Preparing studio',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DabbleFadeSlideIn(
                              delay: const Duration(milliseconds: 70),
                              child: Container(
                                width: 212,
                                height: 212,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: cardSurface,
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(color: ext.hairlineBorder),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.black
                                          .withValues(alpha: 0.06),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AppColors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: ext.hairlineBorder,
                                    ),
                                  ),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          gradient: RadialGradient(
                                            colors: [
                                              scheme.primaryContainer
                                                  .withValues(alpha: 0.45),
                                              scheme.secondaryContainer
                                                  .withValues(alpha: 0.2),
                                              Colors.transparent,
                                            ],
                                            radius: 0.88,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(20),
                                        child: SvgPicture.asset(
                                          AppAssets.butterflyPage,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            DabbleFadeSlideIn(
                              delay: const Duration(milliseconds: 140),
                              child: Column(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.palette_rounded,
                                      size: 22,
                                      color: scheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Dabble',
                                    style: Theme.of(context)
                                        .textTheme
                                        .displaySmall
                                        ?.copyWith(color: scheme.primary),
                                  ),
                                  const SizedBox(height: 8),
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 280),
                                    child: Text(
                                      'A quiet sketchbook studio for every page, brush, and palette.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    DabbleFadeSlideIn(
                      delay: const Duration(milliseconds: 210),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DabblePressScale(
                            pressedScale: 0.97,
                            child: ElevatedButton(
                              onPressed:
                                  _continuingAsGuest ? null : _openSignIn,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                              ),
                              child: const Text('Get started'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          DabblePressScale(
                            pressedScale: 0.97,
                            enabled: !_continuingAsGuest,
                            child: OutlinedButton(
                              onPressed:
                                  _continuingAsGuest ? null : _continueAsGuest,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              child: Text(
                                _continuingAsGuest
                                    ? 'Opening studio...'
                                    : 'Continue as guest',
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Sync creations across devices or start right away offline',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
