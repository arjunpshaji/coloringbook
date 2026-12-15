import 'dart:async';

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/auth/domain/models/studio_user.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:coloring_book_app/features/auth/presentation/sign_in_screen.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:coloring_book_app/features/onboarding/presentation/theme_picker_screen.dart';
import 'package:coloring_book_app/features/onboarding/presentation/widgets/theme_picker_section.dart';
import 'package:material_ui/material_ui.dart';

/// Dabble studio settings for account status, appearance & color themes,
/// haptics, and paper grain.
class SettingsScreen extends StatefulWidget {
  final StudioPreferences studioPreferences;
  final TemplateRepository templateRepository;
  final ArtworkStorageRepository storageRepository;
  final AuthRepository? authRepository;
  final bool embeddedInShell;
  final ValueNotifier<int>? refreshTrigger;

  const SettingsScreen({
    super.key,
    required this.studioPreferences,
    required this.templateRepository,
    required this.storageRepository,
    this.authRepository,
    this.embeddedInShell = false,
    this.refreshTrigger,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _templateCount = 0;
  int _artworkCount = 0;
  int _favoriteCount = 0;
  StudioUser? _user;
  StreamSubscription<StudioUser?>? _authSub;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_loadCounts);
    _user = widget.authRepository?.currentUser;
    _authSub = widget.authRepository?.authStateChanges.listen((next) {
      if (mounted) setState(() => _user = next);
    });
    _loadCounts();
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_loadCounts);
      widget.refreshTrigger?.addListener(_loadCounts);
    }
    if (oldWidget.authRepository != widget.authRepository) {
      _authSub?.cancel();
      _user = widget.authRepository?.currentUser;
      _authSub = widget.authRepository?.authStateChanges.listen((next) {
        if (mounted) setState(() => _user = next);
      });
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_loadCounts);
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _loadCounts() async {
    final templates = await widget.templateRepository.getTemplates();
    final artworks = await widget.storageRepository.listArtworks();
    final favs = await widget.templateRepository.getFavoriteIds();
    if (!mounted) return;
    setState(() {
      _templateCount = templates.length;
      _artworkCount = artworks.length;
      _favoriteCount = favs.length;
    });
  }

  void _openSignIn() {
    final authRepo = widget.authRepository;
    if (authRepo == null) return;
    widget.studioPreferences.triggerHaptic();
    Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => SignInScreen(
          authRepository: authRepo,
          studioPreferences: widget.studioPreferences,
          showGuestOption: false,
          onAuthenticated: () {
            if (mounted) {
              Navigator.pop(context);
              setState(() => _user = authRepo.currentUser);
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

  Future<void> _signOut() async {
    final authRepo = widget.authRepository;
    if (authRepo == null) return;
    widget.studioPreferences.triggerHaptic();
    await authRepo.signOut();
    if (!mounted) return;
    setState(() => _user = null);
    ColoringSnackbar.show(
      context,
      message: 'Signed out of account',
      type: ColoringSnackbarType.info,
    );
  }

  void _openFullThemePicker() {
    widget.studioPreferences.triggerHaptic();
    Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => ThemePickerScreen(
          studioPreferences: widget.studioPreferences,
          isOnboardingStep: false,
          onComplete: () => Navigator.maybePop(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    final user = _user;
    final isSignedInUser = user != null && !user.isGuest;
    final accountTitle = isSignedInUser
        ? user.displayName
        : (user?.isGuest == true ? 'Guest Artist' : 'Dabble Studio');
    final accountSubtitle = isSignedInUser && user.email != null
        ? user.email!
        : '$_templateCount pages · $_artworkCount saved · $_favoriteCount favorites';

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
          child: AnimatedBuilder(
            animation: widget.studioPreferences,
            builder: (context, _) {
              final prefs = widget.studioPreferences;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  widget.embeddedInShell ? 104 : 28,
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
                                                color:
                                                    scheme.onPrimaryContainer,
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
                                        borderRadius:
                                            BorderRadius.circular(999),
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
                                if (widget.authRepository != null) ...[
                                  const SizedBox(height: 12),
                                  Divider(height: 1, color: ext.hairlineBorder),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          isSignedInUser
                                              ? '$_templateCount pages · $_artworkCount saved'
                                              : 'Sign in to link your studio account',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                      if (isSignedInUser)
                                        TextButton.icon(
                                          onPressed: _signOut,
                                          icon: const Icon(
                                            Icons.logout_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Sign out'),
                                        )
                                      else
                                        ElevatedButton(
                                          onPressed: _openSignIn,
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
                              StudioThemePickerSection(
                                studioPreferences: prefs,
                                showLivePreview: false,
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: _openFullThemePicker,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      SwitchListTile.adaptive(
                                        value: prefs.hapticEnabled,
                                        onChanged: (val) =>
                                            prefs.setHapticEnabled(val),
                                        activeThumbColor: scheme.primary,
                                        title: Text(
                                          'Haptic brush feedback',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        subtitle: Text(
                                          'Subtle tap when switching tools or pigments',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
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
                                              children: PaperGrain.values
                                                  .map((grain) {
                                                final selected =
                                                    prefs.paperGrain == grain;
                                                return ChoiceChip(
                                                  label: Text(grain.label),
                                                  selected: selected,
                                                  onSelected: (_) => prefs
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
                                                  color:
                                                      scheme.onSurfaceVariant,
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
              );
            },
          ),
        ),
      ),
    );
  }
}
