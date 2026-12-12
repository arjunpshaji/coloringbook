import 'dart:math';
import 'dart:typed_data';

import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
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
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_builder/responsive_builder.dart';
import 'package:shimmer/shimmer.dart';

/// Main coloring book gallery with tag chips, favorites filter, pagination,
/// and local saved artwork status badges.
class GalleryScreen extends StatefulWidget {
  final TemplateRepository templateRepository;
  final ArtworkStorageRepository storageRepository;
  final GalleryExportService exportService;
  final ShareService shareService;

  const GalleryScreen({
    super.key,
    required this.templateRepository,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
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
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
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
  }

  Future<void> _openCanvas(ColoringTemplate template) async {
    final existing = _savedByTemplate[template.id];
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SvgPaintScreen(
          template: template,
          existingArtwork: existing,
          storageRepository: widget.storageRepository,
          exportService: widget.exportService,
          shareService: widget.shareService,
        ),
      ),
    );
    await _loadAll();
  }

  Future<void> _openCreations() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ColoredImagesScreen(
          storageRepository: widget.storageRepository,
          exportService: widget.exportService,
          shareService: widget.shareService,
        ),
      ),
    );
    await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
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
          decoration: const BoxDecoration(gradient: AppColors.screenGradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'Coloring ',
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 22,
                        fontWeight: FontWeight.w300,
                        color: AppColors.primary,
                      ),
                    ),
                    TextSpan(
                      text: 'Images',
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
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
                        ? AppColors.toolRed
                        : AppColors.primary,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: IconButton(
                    tooltip: 'My Creations',
                    onPressed: _openCreations,
                    icon: Badge(
                      isLabelVisible: _savedByTemplate.isNotEmpty,
                      label: Text('${_savedByTemplate.length}'),
                      backgroundColor: AppColors.primary,
                      child: SvgPicture.asset(
                        AppAssets.myDownloadsIcon,
                        width: 26,
                        height: 26,
                        colorFilter: const ColorFilter.mode(
                          AppColors.primary,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _loadAll,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 52,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: TagChipWidget(
                                label: 'All',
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
                        padding: const EdgeInsets.all(12),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (_, _) => Shimmer.fromColors(
                              baseColor: Colors.grey.shade200,
                              highlightColor: Colors.white,
                              child: Container(
                                margin: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                            childCount: 6,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: 0.85,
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
                                  size: 56,
                                  color: AppColors.primary.withValues(alpha: 0.4),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _favoritesOnly
                                      ? 'No favorite coloring pages yet'
                                      : 'No coloring pages match these tags',
                                  style: const TextStyle(
                                    fontFamily: 'Fredoka',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textHighEmphasisLight,
                                  ),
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
                              return IllustrationCardWidget(
                                title: template.title,
                                svgAssetPath: template.isAssetSvg
                                    ? template.svgSource
                                    : null,
                                previewBytes: savedThumb,
                                isColored: _savedByTemplate.containsKey(
                                  template.id,
                                ),
                                isFavorite: _favoriteIds.contains(template.id),
                                onFavoriteToggle: () =>
                                    _toggleFavorite(template.id),
                                onTap: () => _openCanvas(template),
                              );
                            },
                            childCount: pageItems.length,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: 0.85,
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
