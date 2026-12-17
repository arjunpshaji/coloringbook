import 'dart:ui' as ui;

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_tag.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/onboarding/presentation/theme_picker_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Stitch-designed Mindful Studio Home Hub (`Dabble — Studio Home`) featuring
/// a studio greeting header, Resume Studio split banner, mood filter pills,
/// frosted Liquid Glass Daily Spotlight showcase, and Fresh Sheets 2-up grid.
class HomeScreen extends ConsumerStatefulWidget {
  final bool embeddedInShell;

  const HomeScreen({
    super.key,
    this.embeddedInShell = false,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int? _selectedTagId;

  String _mindfulGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning · Unhurried sketchbook';
    if (hour < 17) return 'Good afternoon · Calm studio space';
    return 'Good evening · Unhurried sketchbook';
  }

  Future<void> _openTemplate(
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
      if (!mounted) return;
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
    if (!mounted) return;
    await ref.read(artworksProvider.notifier).refresh();
  }

  void _openThemePicker() {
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
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    final templatesAsync = ref.watch(templatesProvider);
    final tagsAsync = ref.watch(tagsProvider);
    final artworksAsync = ref.watch(artworksProvider);
    final favsAsync = ref.watch(favoritesProvider);
    final user = ref.watch(authUserProvider).value;

    final templates = templatesAsync.value ?? const <ColoringTemplate>[];
    final tags = tagsAsync.value ?? const <ColoringTag>[];
    final library = artworksAsync.value ?? const ArtworksLibraryState();
    final favoriteIds = favsAsync.value ?? const <String>{};
    final isLoading = templatesAsync.isLoading || artworksAsync.isLoading;

    final latestArtwork =
        library.artworks.isNotEmpty ? library.artworks.first : null;
    final latestThumbBytes =
        latestArtwork != null ? library.previews[latestArtwork.id] : null;
    final starterTemplate = templates.isNotEmpty ? templates.first : null;
    final resumeTemplate = latestArtwork != null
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

    final filteredSheets = _selectedTagId == null
        ? templates
        : templates
            .where((t) => t.tagIds.contains(_selectedTagId))
            .toList(growable: false);
    final freshSheets = filteredSheets.take(4).toList(growable: false);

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
              ref.invalidate(tagsProvider);
              await ref.read(artworksProvider.notifier).refresh();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                widget.embeddedInShell ? 108 : 28,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Studio Top Header
                        DabbleFadeSlideIn(
                          child: _StudioTopHeader(
                            greeting: _mindfulGreeting(),
                            themeLabel: ext.colorTheme.label,
                            userInitial: user != null && !user.isGuest
                                ? user.initial
                                : null,
                            onTapTheme: _openThemePicker,
                            onTapAvatar: () {
                              ref
                                  .read(studioPreferencesProvider.notifier)
                                  .triggerHaptic();
                              ref.read(shellTabIndexProvider.notifier).select(3);
                            },
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 2. Resume Studio Split Banner
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 45),
                          child: isLoading && resumeTemplate == null
                              ? _SplitBannerPlaceholder(
                                  surface: cardSurface,
                                  border: ext.hairlineBorder,
                                )
                              : resumeTemplate != null
                                  ? _ResumeStudioSplitBanner(
                                      template: resumeTemplate,
                                      existingArtwork: latestArtwork,
                                      thumbBytes: latestThumbBytes,
                                      onOpenCanvas: () => _openTemplate(
                                        resumeTemplate,
                                        existing: latestArtwork,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                        ),
                        const SizedBox(height: 14),

                        // 3. Mood & Category Filter Strip
                        if (tags.isNotEmpty) ...[
                          DabbleFadeSlideIn(
                            delay: const Duration(milliseconds: 75),
                            child: SizedBox(
                              height: 48,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemCount: tags.length + 1,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final isAll = index == 0;
                                  final label =
                                      isAll ? 'All' : tags[index - 1].name;
                                  final tagId =
                                      isAll ? null : tags[index - 1].id;
                                  final selected = _selectedTagId == tagId;
                                  return _MoodFilterPill(
                                    label: label,
                                    selected: selected,
                                    onTap: () {
                                      ref
                                          .read(
                                            studioPreferencesProvider.notifier,
                                          )
                                          .triggerHaptic();
                                      setState(() => _selectedTagId = tagId);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // 4. Daily Spotlight Showcase with Frosted Glass Strip
                        if (spotlightTemplate != null) ...[
                          DabbleFadeSlideIn(
                            delay: const Duration(milliseconds: 105),
                            child: _DailySpotlightCard(
                              template: spotlightTemplate,
                              savedArtwork:
                                  library.latestByTemplate[spotlightTemplate.id],
                              previewBytes: library.latestByTemplate[
                                          spotlightTemplate.id] !=
                                      null
                                  ? library.previews[library
                                      .latestByTemplate[spotlightTemplate.id]!
                                      .id]
                                  : null,
                              isFavorite:
                                  favoriteIds.contains(spotlightTemplate.id),
                              onToggleFavorite: () {
                                ref
                                    .read(studioPreferencesProvider.notifier)
                                    .triggerHaptic();
                                ref
                                    .read(favoritesProvider.notifier)
                                    .toggle(spotlightTemplate.id);
                              },
                              onOpen: () => _openTemplate(
                                spotlightTemplate,
                                existing: library
                                    .latestByTemplate[spotlightTemplate.id],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // 5. Fresh Sheets Two-Column Studio Grid
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 140),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Fresh sheets',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      ref
                                          .read(
                                            studioPreferencesProvider.notifier,
                                          )
                                          .triggerHaptic();
                                      ref
                                          .read(shellTabIndexProvider.notifier)
                                          .select(1);
                                    },
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                    ),
                                    child: const Text('See all'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (freshSheets.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: cardSurface,
                                    borderRadius: BorderRadius.circular(18),
                                    border:
                                        Border.all(color: ext.hairlineBorder),
                                  ),
                                  child: Text(
                                    'No coloring sheets match this mood yet.',
                                    textAlign: TextAlign.center,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                )
                              else
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final cols =
                                        constraints.maxWidth >= 560 ? 3 : 2;
                                    const spacing = 12.0;
                                    final cardWidth =
                                        (constraints.maxWidth -
                                                spacing * (cols - 1)) /
                                            cols;
                                    return Wrap(
                                      spacing: spacing,
                                      runSpacing: spacing,
                                      children: freshSheets.map((page) {
                                        final existing =
                                            library.latestByTemplate[page.id];
                                        return SizedBox(
                                          width: cardWidth,
                                          child: _FreshSheetGridCard(
                                            template: page,
                                            previewBytes: existing != null
                                                ? library.previews[existing.id]
                                                : null,
                                            onTap: () => _openTemplate(
                                              page,
                                              existing: existing,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    );
                                  },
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
        ),
      ),
    );
  }
}

class _StudioTopHeader extends StatelessWidget {
  final String greeting;
  final String themeLabel;
  final String? userInitial;
  final VoidCallback onTapTheme;
  final VoidCallback onTapAvatar;

  const _StudioTopHeader({
    required this.greeting,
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(
                'Your Studio',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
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
                  constraints:
                      const BoxConstraints(minHeight: 48, maxWidth: 144),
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

class _ResumeStudioSplitBanner extends StatelessWidget {
  final ColoringTemplate template;
  final SavedArtwork? existingArtwork;
  final Uint8List? thumbBytes;
  final VoidCallback onOpenCanvas;

  const _ResumeStudioSplitBanner({
    required this.template,
    required this.existingArtwork,
    required this.thumbBytes,
    required this.onOpenCanvas,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final isResume = existingArtwork != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ext.hairlineBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.24 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ext.hairlineBorder),
            ),
            child: thumbBytes != null
                ? Image.memory(thumbBytes!, fit: BoxFit.contain)
                : (template.isAssetSvg
                    ? SvgPicture.asset(template.svgSource, fit: BoxFit.contain)
                    : Icon(
                        Icons.palette_outlined,
                        color: scheme.primary,
                      )),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isResume
                        ? scheme.secondaryContainer
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isResume ? 'In progress' : 'Ready to color today',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isResume
                          ? scheme.onSecondaryContainer
                          : scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  existingArtwork?.title ?? template.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          DabblePressScale(
            pressedScale: 0.96,
            child: ElevatedButton(
              onPressed: onOpenCanvas,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                minimumSize: const Size(0, 48),
              ),
              child: Text(isResume ? 'Resume page' : 'Start coloring'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MoodFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final idleSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label category',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: AnimatedContainer(
                duration: DabbleMotion.stateChangeDuration,
                curve: DabbleMotion.stateChangeCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected ? scheme.primary : idleSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected ? scheme.primary : ext.hairlineBorder,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailySpotlightCard extends StatelessWidget {
  final ColoringTemplate template;
  final SavedArtwork? savedArtwork;
  final Uint8List? previewBytes;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onOpen;

  const _DailySpotlightCard({
    required this.template,
    required this.savedArtwork,
    required this.previewBytes,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayFill = isDark
        ? AppColors.darkSurfaceContainer.withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.90);
    final overlayBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.85);

    return Container(
      height: 292,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceContainer : AppColors.paperWarmRag,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ext.hairlineBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.26 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: ext.hairlineBorder.withValues(alpha: 0.45),
                    ),
                  ),
                  child: previewBytes != null
                      ? Image.memory(previewBytes!, fit: BoxFit.contain)
                      : (template.isAssetSvg
                          ? SvgPicture.asset(
                              template.svgSource,
                              fit: BoxFit.contain,
                            )
                          : Icon(
                              Icons.auto_awesome_outlined,
                              size: 56,
                              color: scheme.primary,
                            )),
                ),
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
                              'DAILY SPOTLIGHT',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              savedArtwork?.title ?? template.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Semantics(
                        button: true,
                        label: isFavorite
                            ? 'Remove favorite'
                            : 'Favorite ${template.title}',
                        child: IconButton(
                          onPressed: onToggleFavorite,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          padding: EdgeInsets.zero,
                          icon: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceContainerHigh
                                  : Colors.white.withValues(alpha: 0.92),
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
                      const SizedBox(width: 4),
                      DabblePressScale(
                        pressedScale: 0.96,
                        child: ElevatedButton(
                          onPressed: onOpen,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            minimumSize: const Size(0, 48),
                          ),
                          child: const Text('Open'),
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

class _FreshSheetGridCard extends StatelessWidget {
  final ColoringTemplate template;
  final Uint8List? previewBytes;
  final VoidCallback onTap;

  const _FreshSheetGridCard({
    required this.template,
    required this.previewBytes,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;

    return DabblePressScale(
      pressedScale: 0.97,
      child: Material(
        color: cardSurface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ext.hairlineBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 138,
                  color: ext.cardWellSurface,
                  padding: const EdgeInsets.all(10),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: previewBytes != null
                        ? Image.memory(previewBytes!, fit: BoxFit.contain)
                        : (template.isAssetSvg
                            ? SvgPicture.asset(
                                template.svgSource,
                                fit: BoxFit.contain,
                              )
                            : Icon(
                                Icons.palette_outlined,
                                color: scheme.primary,
                              )),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          template.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          template.categoryLabel,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimaryContainer,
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
    );
  }
}

class _SplitBannerPlaceholder extends StatelessWidget {
  final Color surface;
  final Color border;

  const _SplitBannerPlaceholder({
    required this.surface,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 102,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
    );
  }
}
