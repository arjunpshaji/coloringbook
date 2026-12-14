import 'dart:math';
import 'dart:typed_data';

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_tag.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/creations/colored_images_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/coloring_pagination_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/illustration_card_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/tag_chip_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_builder/responsive_builder.dart';
import 'package:shimmer/shimmer.dart';

/// Coloring gallery with tag filter pills, favorites toggle, pagination,
/// and saved status badges styled in Dabble — Mulberry Press.
class GalleryScreen extends StatefulWidget {
  final TemplateRepository templateRepository;
  final ArtworkStorageRepository storageRepository;
  final GalleryExportService exportService;
  final ShareService shareService;
  final StudioPreferences? studioPreferences;
  final bool embeddedInShell;
  final ValueNotifier<int>? refreshTrigger;
  final VoidCallback? onLibraryChanged;

  const GalleryScreen({
    super.key,
    required this.templateRepository,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
    this.studioPreferences,
    this.embeddedInShell = false,
    this.refreshTrigger,
    this.onLibraryChanged,
  });

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<ColoringTag> _tags = [];
  List<ColoringTemplate> _templates = [];
  Set<String> _favoriteIds = {};
  Map<String, SavedArtwork> _savedByTemplate = {};
  Map<String, Uint8List> _savedThumbs = {};

  final List<int> _selectedTagIds = [];
  bool _favoritesOnly = false;
  bool _isLoading = true;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_loadAll);
    _loadAll();
  }

  @override
  void didUpdateWidget(covariant GalleryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_loadAll);
      widget.refreshTrigger?.addListener(_loadAll);
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_loadAll);
    super.dispose();
  }

  Future<void> _loadAll() async {
    if (mounted) setState(() => _isLoading = true);
    final tagsFuture = widget.templateRepository.getTags();
    final favsFuture = widget.templateRepository.getFavoriteIds();
    final templatesFuture = widget.templateRepository.getTemplates(
      tagIds: _selectedTagIds,
    );
    final artworksFuture = widget.storageRepository.listArtworks();

    final tags = await tagsFuture;
    final favs = await favsFuture;
    final templates = await templatesFuture;
    final artworks = await artworksFuture;

    final savedMap = <String, SavedArtwork>{};
    for (final art in artworks) {
      savedMap.putIfAbsent(art.templateId, () => art);
    }

    final thumbEntries = await Future.wait(
      savedMap.entries.map((entry) async {
        final bytes =
            await widget.storageRepository.loadPreviewBytes(entry.value);
        return bytes == null ? null : MapEntry(entry.key, bytes);
      }),
    );
    final thumbsMap = <String, Uint8List>{
      for (final entry in thumbEntries)
        if (entry != null) entry.key: entry.value,
    };

    if (!mounted) return;
    setState(() {
      _tags = tags;
      _favoriteIds = favs;
      _templates = templates;
      _savedByTemplate = savedMap;
      _savedThumbs = thumbsMap;
      _isLoading = false;
    });
  }

  Future<void> _reloadTemplatesOnly() async {
    final templates = await widget.templateRepository.getTemplates(
      tagIds: _selectedTagIds,
    );
    if (!mounted) return;
    setState(() {
      _templates = templates;
      _offset = 0;
    });
  }

  Future<void> _toggleFavorite(String templateId) async {
    final updated = await widget.templateRepository.toggleFavorite(templateId);
    if (!mounted) return;
    setState(() => _favoriteIds = updated);
    widget.onLibraryChanged?.call();
  }

  Future<void> _openCanvas(ColoringTemplate template) async {
    final existing = _savedByTemplate[template.id];
    await Navigator.push(
      context,
      DabbleMotion.route(
        (_) => SvgPaintScreen(
          template: template,
          existingArtwork: existing,
          storageRepository: widget.storageRepository,
          exportService: widget.exportService,
          shareService: widget.shareService,
          studioPreferences: widget.studioPreferences,
        ),
      ),
    );
    await _loadAll();
    widget.onLibraryChanged?.call();
  }

  Future<void> _openCreations() async {
    await Navigator.push(
      context,
      DabbleMotion.route(
        (_) => ColoredImagesScreen(
          storageRepository: widget.storageRepository,
          exportService: widget.exportService,
          shareService: widget.shareService,
          studioPreferences: widget.studioPreferences,
        ),
      ),
    );
    await _loadAll();
    widget.onLibraryChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline =
        isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;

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

        final filtered = _favoritesOnly
            ? _templates
                .where((t) => _favoriteIds.contains(t.id))
                .toList(growable: false)
            : _templates;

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
          decoration: BoxDecoration(
            gradient: isDark
                ? AppColors.darkScreenGradient
                : AppColors.screenGradient,
          ),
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
                        isLabelVisible: _savedByTemplate.isNotEmpty,
                        label: Text('${_savedByTemplate.length}'),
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
                onRefresh: _loadAll,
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
                                  setState(() => _selectedTagIds.clear());
                                  _reloadTemplatesOnly();
                                },
                              ),
                            ),
                            for (final tag in _tags)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: TagChipWidget(
                                  label: tag.name,
                                  isSelected: _selectedTagIds.contains(tag.id),
                                  onTap: () {
                                    setState(() {
                                      if (_selectedTagIds.contains(tag.id)) {
                                        _selectedTagIds.remove(tag.id);
                                      } else {
                                        _selectedTagIds.add(tag.id);
                                      }
                                    });
                                    _reloadTemplatesOnly();
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_isLoading)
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
                              final savedThumb = _savedThumbs[template.id];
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
                                  isColored: _savedByTemplate.containsKey(
                                    template.id,
                                  ),
                                  isFavorite:
                                      _favoriteIds.contains(template.id),
                                  onFavoriteToggle: () =>
                                      _toggleFavorite(template.id),
                                  onTap: () => _openCanvas(template),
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
