import 'dart:ui' as ui;

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/onboarding/presentation/theme_picker_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Stitch-designed Instagram Editorial Feed & Studio Stories homepage powered
/// by Riverpod cached catalog, artwork library, and Liquid Glass overlays.
class HomeScreen extends ConsumerWidget {
  final bool embeddedInShell;

  const HomeScreen({
    super.key,
    this.embeddedInShell = false,
  });

  String _mindfulGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning · Unhurried sketchbook time';
    if (hour < 17) return 'Good afternoon · Calm studio space';
    return 'Good evening · Quiet nighttime coloring';
  }

  Future<void> _openTemplate(
    BuildContext context,
    WidgetRef ref,
    ColoringTemplate template, {
    SavedArtwork? existing,
  }) async {
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    var resolvedExisting = existing;
    if (resolvedExisting == null && ref.read(artworksProvider).isLoading) {
      try {
        final loaded = await ref.read(artworksProvider.future);
        resolvedExisting = loaded.latestByTemplate[template.id];
      } catch (_) {
        // Proceed cleanly if library loading fails.
      }
      if (!context.mounted) return;
    }
    await Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => SvgPaintScreen(
          template: template,
          existingArtwork: resolvedExisting,
        ),
      ),
    );
    await ref.read(artworksProvider.notifier).refresh();
  }

  void _openThemePicker(BuildContext context, WidgetRef ref) {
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

    final templatesAsync = ref.watch(templatesProvider);
    final artworksAsync = ref.watch(artworksProvider);
    final favsAsync = ref.watch(favoritesProvider);
    final user = ref.watch(authUserProvider).value;

    final templates = templatesAsync.value ?? const <ColoringTemplate>[];
    final library = artworksAsync.value ?? const ArtworksLibraryState();
    final favoriteIds = favsAsync.value ?? const <String>{};
    final isLoading = templatesAsync.isLoading || artworksAsync.isLoading;

    final latestArtwork =
        library.artworks.isNotEmpty ? library.artworks.first : null;
    final latestThumbBytes =
        latestArtwork != null ? library.previews[latestArtwork.id] : null;
    final starterTemplate = templates.isNotEmpty ? templates.first : null;
    final heroTemplate = latestArtwork != null
        ? (templates
                .where((t) => t.id == latestArtwork.templateId)
                .firstOrNull ??
            ColoringTemplate(
              id: latestArtwork.templateId,
              title: latestArtwork.title,
              svgSource: latestArtwork.svgSource,
              isAssetSvg: latestArtwork.isAssetSvg,
            ))
        : starterTemplate;
    final spotlightTemplate = templates.length > 2
        ? templates[2]
        : (templates.isNotEmpty ? templates.first : null);

    return Container(
      decoration: BoxDecoration(gradient: ext.screenGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: scheme.primary,
            onRefresh: () async {
              ref.invalidate(templatesProvider);
              await ref.read(artworksProvider.notifier).refresh();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                embeddedInShell ? 108 : 28,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Minimal Editorial Top Header + Mindful Greeting
                        DabbleFadeSlideIn(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _EditorialTopBar(
                                themeLabel: ext.colorTheme.label,
                                userInitial: user != null && !user.isGuest
                                    ? user.initial
                                    : null,
                                onTapTheme: () => _openThemePicker(context, ref),
                                onTapAvatar: () {
                                  ref
                                      .read(studioPreferencesProvider.notifier)
                                      .triggerHaptic();
                                  ref
                                      .read(shellTabIndexProvider.notifier)
                                      .select(3);
                                },
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _mindfulGreeting(),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 2. Instagram-style Studio Stories Tray
                        if (templates.isNotEmpty) ...[
                          DabbleFadeSlideIn(
                            delay: const Duration(milliseconds: 50),
                            child: SizedBox(
                              height: 102,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: templates.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 14),
                                itemBuilder: (context, index) {
                                  final page = templates[index];
                                  final existing =
                                      library.latestByTemplate[page.id];
                                  return _StudioStoryRing(
                                    template: page,
                                    isStarted: existing != null,
                                    onTap: () => _openTemplate(
                                      context,
                                      ref,
                                      page,
                                      existing: existing,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // 3. Full-Bleed Editorial Showcase Card with Frosted
                        // Liquid Glass Overlay
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 90),
                          child: isLoading && heroTemplate == null
                              ? _HeroPlaceholderCard(
                                  surface: cardSurface,
                                  border: ext.hairlineBorder,
                                )
                              : heroTemplate != null
                                  ? _EditorialHeroCard(
                                      template: heroTemplate,
                                      existingArtwork: latestArtwork,
                                      thumbBytes: latestThumbBytes,
                                      isFavorite:
                                          favoriteIds.contains(heroTemplate.id),
                                      themeLabel: ext.colorTheme.label,
                                      onToggleFavorite: () {
                                        ref
                                            .read(
                                              studioPreferencesProvider
                                                  .notifier,
                                            )
                                            .triggerHaptic();
                                        ref
                                            .read(favoritesProvider.notifier)
                                            .toggle(heroTemplate.id);
                                      },
                                      onOpenCanvas: () => _openTemplate(
                                        context,
                                        ref,
                                        heroTemplate,
                                        existing: latestArtwork,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                        ),
                        const SizedBox(height: 18),

                        // 4. Secondary Editorial Feed / Curated Spotlight Card
                        if (spotlightTemplate != null)
                          DabbleFadeSlideIn(
                            delay: const Duration(milliseconds: 140),
                            child: _CuratedSpotlightCard(
                              template: spotlightTemplate,
                              pageCount: templates.length,
                              onBrowse: () {
                                ref
                                    .read(studioPreferencesProvider.notifier)
                                    .triggerHaptic();
                                ref
                                    .read(shellTabIndexProvider.notifier)
                                    .select(1);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorialTopBar extends StatelessWidget {
  final String themeLabel;
  final String? userInitial;
  final VoidCallback onTapTheme;
  final VoidCallback onTapAvatar;

  const _EditorialTopBar({
    required this.themeLabel,
    required this.userInitial,
    required this.onTapTheme,
    required this.onTapAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Text(
                'Dabble',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Semantics(
                  button: true,
                  label: 'Active theme: $themeLabel',
                  onTap: onTapTheme,
                  excludeSemantics: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onTapTheme,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Center(
                          widthFactor: 1.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: chipSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: ext.hairlineBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    themeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Choose studio theme',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: EdgeInsets.zero,
          onPressed: onTapTheme,
          icon: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: chipSurface,
              shape: BoxShape.circle,
              border: Border.all(color: ext.hairlineBorder),
            ),
            child: Icon(
              Icons.palette_outlined,
              size: 18,
              color: scheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 2),
        IconButton(
          tooltip: 'Account & settings',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: EdgeInsets.zero,
          onPressed: onTapAvatar,
          icon: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: userInitial != null
                ? Text(
                    userInitial!,
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  )
                : Icon(
                    Icons.person_outline_rounded,
                    size: 19,
                    color: scheme.onPrimaryContainer,
                  ),
          ),
        ),
      ],
    );
  }
}

class _StudioStoryRing extends StatelessWidget {
  final ColoringTemplate template;
  final bool isStarted;
  final VoidCallback onTap;

  const _StudioStoryRing({
    required this.template,
    required this.isStarted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DabblePressScale(
      pressedScale: 0.94,
      child: Semantics(
        button: true,
        label: 'Open ${template.title} coloring page',
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: SizedBox(
              width: 74,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isStarted
                          ? LinearGradient(
                              colors: [
                                scheme.outlineVariant,
                                scheme.outlineVariant,
                              ],
                            )
                          : LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                scheme.primary,
                                scheme.secondary,
                              ],
                            ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? AppColors.darkBackground
                            : AppColors.backgroundLight,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white,
                          border: Border.all(
                            color: ext.hairlineBorder.withValues(alpha: 0.45),
                          ),
                        ),
                        padding: const EdgeInsets.all(8),
                        child: template.isAssetSvg
                            ? SvgPicture.asset(
                                template.svgSource,
                                fit: BoxFit.contain,
                              )
                            : Icon(
                                Icons.auto_awesome_outlined,
                                size: 22,
                                color: scheme.primary,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    template.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorialHeroCard extends StatelessWidget {
  final ColoringTemplate template;
  final SavedArtwork? existingArtwork;
  final Uint8List? thumbBytes;
  final bool isFavorite;
  final String themeLabel;
  final VoidCallback onToggleFavorite;
  final VoidCallback onOpenCanvas;

  const _EditorialHeroCard({
    required this.template,
    required this.existingArtwork,
    required this.thumbBytes,
    required this.isFavorite,
    required this.themeLabel,
    required this.onToggleFavorite,
    required this.onOpenCanvas,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isResume = existingArtwork != null;

    final overlayFill = isDark
        ? AppColors.darkSurfaceContainer.withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.88);
    final overlayBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.white.withValues(alpha: 0.82);

    return Container(
      height: 368,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceContainer : AppColors.paperWarmRag,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ext.hairlineBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Framed gallery-wall paper mat around line art
          Positioned.fill(
            child: InkWell(
              onTap: onOpenCanvas,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 46, 18, 92),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: ext.hairlineBorder.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Center(
                    child: thumbBytes != null
                        ? Image.memory(
                            thumbBytes!,
                            fit: BoxFit.contain,
                          )
                        : (template.isAssetSvg
                            ? SvgPicture.asset(
                                template.svgSource,
                                fit: BoxFit.contain,
                              )
                            : Icon(
                                Icons.palette_outlined,
                                size: 64,
                                color: scheme.primary,
                              )),
                  ),
                ),
              ),
            ),
          ),

          // Top frosted pill indicators
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _FrostedStatusPill(
                      label: isResume
                          ? 'Active sheet · $themeLabel'
                          : 'Featured · $themeLabel',
                      backgroundColor: overlayFill,
                      borderColor: overlayBorder,
                      textColor: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _FrostedStatusPill(
                  label: isResume ? 'In progress' : 'Fresh sheet',
                  backgroundColor: isResume
                      ? scheme.primaryContainer.withValues(alpha: 0.92)
                      : overlayFill,
                  borderColor: overlayBorder,
                  textColor:
                      isResume ? scheme.onPrimaryContainer : scheme.onSurface,
                ),
              ],
            ),
          ),

          // Bottom Liquid Glass overlay bar
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  decoration: BoxDecoration(
                    color: overlayFill,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: overlayBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isResume ? 'Continue coloring' : 'Ready to color today',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              existingArtwork?.title ?? template.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: isFavorite
                            ? 'Remove favorite'
                            : 'Favorite ${template.title}',
                        child: IconButton(
                          onPressed: onToggleFavorite,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          padding: EdgeInsets.zero,
                          icon: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceContainerHigh
                                  : Colors.white.withValues(alpha: 0.9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 19,
                              color: isFavorite
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      DabblePressScale(
                        pressedScale: 0.96,
                        child: ElevatedButton(
                          onPressed: onOpenCanvas,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 11,
                            ),
                            minimumSize: const Size(0, 44),
                          ),
                          child: Text(
                            isResume ? 'Resume page' : 'Start coloring',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CuratedSpotlightCard extends StatelessWidget {
  final ColoringTemplate template;
  final int pageCount;
  final VoidCallback onBrowse;

  const _CuratedSpotlightCard({
    required this.template,
    required this.pageCount,
    required this.onBrowse,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayFill = isDark
        ? AppColors.darkSurfaceContainer.withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.88);
    final overlayBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.white.withValues(alpha: 0.82);

    return Container(
      height: 190,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceContainer
            : AppColors.paperColdPress,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ext.hairlineBorder),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 74),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: ext.hairlineBorder.withValues(alpha: 0.45),
                ),
              ),
              child: template.isAssetSvg
                  ? SvgPicture.asset(
                      template.svgSource,
                      fit: BoxFit.contain,
                    )
                  : Icon(
                      Icons.collections_outlined,
                      size: 48,
                      color: scheme.secondary,
                    ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: overlayFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: overlayBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Curated folio',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.secondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$pageCount coloring pages in library',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: onBrowse,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 48),
                        ),
                        child: const Text('Browse'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FrostedStatusPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  const _FrostedStatusPill({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPlaceholderCard extends StatelessWidget {
  final Color surface;
  final Color border;

  const _HeroPlaceholderCard({
    required this.surface,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 368,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
      ),
    );
  }
}
