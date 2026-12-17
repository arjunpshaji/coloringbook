import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/onboarding/presentation/widgets/theme_picker_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Onboarding & standalone studio theme picker screen matching Stitch's
/// "Dabble — Choose Your Studio Look" design.
class ThemePickerScreen extends ConsumerWidget {
  final VoidCallback onComplete;
  final bool isOnboardingStep;

  const ThemePickerScreen({
    super.key,
    required this.onComplete,
    this.isOnboardingStep = true,
  });

  Future<void> _applyAndContinue(WidgetRef ref) async {
    final notifier = ref.read(studioPreferencesProvider.notifier);
    notifier.triggerHaptic();
    if (isOnboardingStep) {
      await notifier.completeOnboarding();
    }
    onComplete();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    return Container(
      decoration: BoxDecoration(gradient: ext.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          centerTitle: true,
          leading: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: IconButton(
              tooltip: 'Back',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cardSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: ext.hairlineBorder),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          title: Text(
            'Choose your studio look',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          actions: [
            if (isOnboardingStep)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Step 2 of 2',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: const DabbleFadeSlideIn(
                        child: StudioThemePickerSection(
                          showLivePreview: true,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: cardSurface.withValues(alpha: 0.94),
                  border: Border(top: BorderSide(color: ext.hairlineBorder)),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DabblePressScale(
                          pressedScale: 0.97,
                          child: ElevatedButton(
                            onPressed: () => _applyAndContinue(ref),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                            ),
                            child: Text(
                              isOnboardingStep
                                  ? 'Apply theme & start coloring'
                                  : 'Done',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You can switch themes anytime in Studio settings',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
