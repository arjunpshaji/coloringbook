import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/auth/presentation/sign_in_screen.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:coloring_book_app/features/onboarding/presentation/theme_picker_screen.dart';
import 'package:coloring_book_app/features/onboarding/presentation/widgets/theme_picker_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Dabble studio settings powered by Riverpod for account status, appearance
/// & whole-app color themes, haptics, and paper grain.
class SettingsScreen extends ConsumerWidget {
  final bool embeddedInShell;

  const SettingsScreen({
    super.key,
    this.embeddedInShell = false,
  });

  void _openSignIn(BuildContext context, WidgetRef ref) {
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => SignInScreen(
          showGuestOption: false,
          onAuthenticated: () {
            ref.invalidate(authUserProvider);
            if (context.mounted) {
              Navigator.pop(context);
              ColoringSnackbar.show(
                context,
                message: 'Signed in to Dabble Studio',
                type: ColoringSnackbarType.success,
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    await ref.read(authRepositoryProvider).signOut();
    if (!context.mounted) return;
    ColoringSnackbar.show(
      context,
      message: 'Signed out — continuing locally',
      type: ColoringSnackbarType.info,
    );
  }

  void _openFullThemePicker(BuildContext context, WidgetRef ref) {
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => ThemePickerScreen(
          isOnboardingStep: false,
          onComplete: () => Navigator.pop(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    final prefs = ref.watch(studioPreferencesProvider);
    final prefsNotifier = ref.read(studioPreferencesProvider.notifier);
    final user = ref.watch(authUserProvider).value;
    final templateCount = ref.watch(templatesProvider).value?.length ?? 0;
    final artworkCount =
        ref.watch(artworksProvider).value?.artworks.length ?? 0;
    final favoriteCount = ref.watch(favoritesProvider).value?.length ?? 0;

    final isSignedInUser = user != null && !user.isGuest;
    final accountTitle = isSignedInUser
        ? user.displayName
        : (user?.isGuest == true ? 'Guest Artist' : 'Dabble Studio');
    final accountSubtitle = isSignedInUser && user.email != null
        ? user.email!
        : '$templateCount pages · $artworkCount saved · $favoriteCount favorites';

    return Container(
      decoration: BoxDecoration(gradient: ext.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'Studio settings',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              embeddedInShell ? 104 : 28,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DabbleFadeSlideIn(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ext.hairlineBorder),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: isSignedInUser
                                      ? Text(
                                          user.initial,
                                          style: TextStyle(
                                            fontFamily: 'Fredoka',
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onPrimaryContainer,
                                          ),
                                        )
                                      : Icon(
                                          Icons.palette_rounded,
                                          color: scheme.primary,
                                        ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        accountTitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        accountSubtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.secondaryContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    isSignedInUser ? 'Account' : 'Local',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Divider(height: 1, color: ext.hairlineBorder),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    isSignedInUser
                                        ? '$templateCount pages · $artworkCount saved'
                                        : 'Sign in to link your studio account',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                                if (isSignedInUser)
                                  TextButton.icon(
                                    onPressed: () => _signOut(context, ref),
                                    icon: const Icon(
                                      Icons.logout_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Sign out'),
                                  )
                                else
                                  ElevatedButton(
                                    onPressed: () => _openSignIn(context, ref),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                    ),
                                    child: const Text('Sign in'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    DabbleFadeSlideIn(
                      delay: const Duration(milliseconds: 70),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const StudioThemePickerSection(
                            showLivePreview: false,
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () =>
                                  _openFullThemePicker(context, ref),
                              icon: const Icon(
                                Icons.palette_outlined,
                                size: 17,
                              ),
                              label: const Text('Open live theme preview'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DabbleFadeSlideIn(
                      delay: const Duration(milliseconds: 140),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Canvas & paper',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: cardSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: ext.hairlineBorder),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SwitchListTile.adaptive(
                                    value: prefs.hapticEnabled,
                                    onChanged: (val) =>
                                        prefsNotifier.setHapticEnabled(val),
                                    activeThumbColor: scheme.primary,
                                    title: Text(
                                      'Haptic brush feedback',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    subtitle: Text(
                                      'Subtle tap when switching tools or pigments',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    color: ext.hairlineBorder,
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Paper grain',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Sets the surface tone behind your coloring page.',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children:
                                              PaperGrain.values.map((grain) {
                                            final selected =
                                                prefs.paperGrain == grain;
                                            return ChoiceChip(
                                              label: Text(grain.label),
                                              selected: selected,
                                              onSelected: (_) => prefsNotifier
                                                  .setPaperGrain(grain),
                                              selectedColor: scheme.primary,
                                              backgroundColor:
                                                  ext.cardWellSurface,
                                              labelStyle: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: selected
                                                    ? scheme.onPrimary
                                                    : scheme.onSurface,
                                              ),
                                              side: BorderSide(
                                                color: selected
                                                    ? scheme.primary
                                                    : ext.hairlineBorder,
                                              ),
                                              shape: const StadiumBorder(),
                                            );
                                          }).toList(),
                                        ),
                                        const SizedBox(height: 14),
                                        Divider(
                                          height: 1,
                                          color: ext.hairlineBorder,
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.folder_outlined,
                                              size: 20,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                'Artworks are stored locally on your device in high resolution.',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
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
          ),
        ),
      ),
    );
  }
}
