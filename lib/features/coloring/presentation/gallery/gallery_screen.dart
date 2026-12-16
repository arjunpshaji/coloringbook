import 'dart:math';

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_tag.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/creations/colored_images_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/coloring_pagination_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/illustration_card_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/tag_chip_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_builder/responsive_builder.dart';
import 'package:shimmer/shimmer.dart';

/// Coloring gallery with tag filter pills, favorites toggle, pagination,
/// and saved status badges powered by Riverpod cached catalog & creations.
class GalleryScreen extends ConsumerStatefulWidget {
  final bool embeddedInShell;

  const GalleryScreen({
    super.key,
    this.embeddedInShell = false,
  });

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  final Set<int> _selectedTagIds = {};
  bool _favoritesOnly = false;
  int _offset = 0;

  Future<void> _openCanvas(
    ColoringTemplate template,
    SavedArtwork? existing,
  ) async {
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
    await ref.read(artworksProvider.notifier).refresh();
  }

  Future<void> _openCreations() async {
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    await Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => const ColoredImagesScreen(),
      ),
    );
    await ref.read(artworksProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = ext.hairlineBorder;

    final tagsAsync = ref.watch(tagsProvider);
    final templatesAsync = ref.watch(templatesProvider);
    final favsAsync = ref.watch(favoritesProvider);
    final artworksAsync = ref.watch(artworksProvider);

    final tags = tagsAsync.value ?? const <ColoringTag>[];
    final allTemplates = templatesAsync.value ?? const <ColoringTemplate>[];
    final favoriteIds = favsAsync.value ?? const <String>{};
    final library = artworksAsync.value ?? const ArtworksLibraryState();
    final isLoading = templatesAsync.isLoading || artworksAsync.isLoading;

    final tagFiltered = _selectedTagIds.isEmpty
        ? allTemplates
        : allTemplates
            .where((t) => _selectedTagIds.any(t.tagIds.contains))
            .toList(growable: false);
    final filtered = _favoritesOnly
        ? tagFiltered
            .where((t) => favoriteIds.contains(t.id))
            .toList(growable: false)
        : tagFiltered;

    return ResponsiveBuilder(
      builder: (context, sizing) {
        final deviceType = sizing.deviceScreenType;
        final int crossAxisCount = switch (deviceType) {
          DeviceScreenType.desktop => 4,
          DeviceScreenType.tablet => 3,
          _ => 2,
        };
        final int itemsPerPage =
            deviceType == DeviceScreenType.desktop ? 12 : 10;

        final int totalPages =
            filtered.isEmpty ? 1 : (filtered.length / itemsPerPage).ceil();
        final int safeOffset = _offset.clamp(
          0,
          max(0, (totalPages - 1) * itemsPerPage),
        );
        final pageItems = filtered
            .skip(safeOffset)
            .take(itemsPerPage)
            .toList(growable: false);

        return Container(
          decoration: BoxDecoration(gradient: ext.screenGradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(
                'Coloring gallery',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              actions: [
                IconButton(
                  tooltip:
                      _favoritesOnly ? 'Show All' : 'Show Favorites Only',
                  onPressed: () {
                    setState(() {
                      _favoritesOnly = !_favoritesOnly;
                      _offset = 0;
                    });
                  },
                  icon: Icon(
                    _favoritesOnly
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _favoritesOnly
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
                if (!widget.embeddedInShell)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: IconButton(
                      tooltip: 'My Creations',
                      onPressed: _openCreations,
                      icon: Badge(
                        isLabelVisible: library.latestByTemplate.isNotEmpty,
                        label: Text('${library.latestByTemplate.length}'),
                        backgroundColor: scheme.primary,
                        child: Icon(
                          Icons.collections_bookmark_outlined,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
            body: SafeArea(
              top: false,
              bottom: !widget.embeddedInShell,
              child: RefreshIndicator(
                color: scheme.primary,
                onRefresh: () async {
                  ref.invalidate(tagsProvider);
                  ref.invalidate(templatesProvider);
                  ref.invalidate(favoritesProvider);
                  await ref.read(artworksProvider.notifier).refresh();
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Text(
                          'Pick a clean line drawing to start coloring.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 52,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: TagChipWidget(
                                label: 'All pages',
                                isSelected: _selectedTagIds.isEmpty,
                                onTap: () {
                                  setState(() {
                                    _selectedTagIds.clear();
                                    _offset = 0;
                                  });
                                },
                              ),
                            ),
                            for (final tag in tags)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: TagChipWidget(
                                  label: tag.name,
                                  isSelected: _selectedTagIds.contains(tag.id),
                                  onTap: () {
                                    setState(() {
                                      if (!_selectedTagIds.remove(tag.id)) {
                                        _selectedTagIds.add(tag.id);
                                      }
                                      _offset = 0;
                                    });
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (isLoading && allTemplates.isEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.all(10),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (_, _) => Shimmer.fromColors(
                              baseColor: isDark
                                  ? AppColors.darkSurfaceContainerHigh
                                  : AppColors.surfaceContainer,
                              highlightColor: scheme.surface,
                              child: Container(
                                margin: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: scheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: hairline),
                                ),
                              ),
                            ),
                            childCount: 6,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: 0.78,
                          ),
                        ),
                      )
                    else if (pageItems.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.filter_none_rounded,
                                  size: 52,
                                  color: scheme.primary.withValues(alpha: 0.45),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _favoritesOnly
                                      ? 'No favorite coloring pages yet'
                                      : 'No coloring pages match these tags',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else ...[
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (_, index) {
                              final template = pageItems[index];
                              final saved =
                                  library.latestByTemplate[template.id];
                              final savedThumb = saved != null
                                  ? library.previews[saved.id]
                                  : null;
                              return DabbleFadeSlideIn(
                                delay: Duration(
                                  milliseconds: 35 * (index % 6),
                                ),
                                offsetY: 8.0,
                                duration: const Duration(milliseconds: 320),
                                child: IllustrationCardWidget(
                                  title: template.title,
                                  subtitle: template.categoryLabel,
                                  metaLabel: '${template.estimatedMinutes}m',
                                  svgAssetPath: template.isAssetSvg
                                      ? template.svgSource
                                      : null,
                                  previewBytes: savedThumb,
                                  isColored: saved != null,
                                  isFavorite:
                                      favoriteIds.contains(template.id),
                                  onFavoriteToggle: () {
                                    ref
                                        .read(
                                          studioPreferencesProvider.notifier,
                                        )
                                        .triggerHaptic();
                                    ref
                                        .read(favoritesProvider.notifier)
                                        .toggle(template.id);
                                  },
                                  onTap: () => _openCanvas(template, saved),
                                ),
                              );
                            },
                            childCount: pageItems.length,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: 0.78,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: ColoringBookPaginationWidget(
                          totalPages: totalPages,
                          currentOffset: safeOffset,
                          itemsPerPage: itemsPerPage,
                          onIndexClicked: (nextOffset) =>
                              setState(() => _offset = nextOffset),
                        ),
                      ),
                      if (widget.embeddedInShell)
                        const SliverToBoxAdapter(
                          child: SizedBox(height: 92),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
