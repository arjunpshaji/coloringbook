import 'dart:typed_data';

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/illustration_card_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_builder/responsive_builder.dart';

/// Displays all locally saved colored artworks ("My Creations").
class ColoredImagesScreen extends StatefulWidget {
  final ArtworkStorageRepository storageRepository;
  final GalleryExportService exportService;
  final ShareService shareService;
  final StudioPreferences? studioPreferences;
  final bool embeddedInShell;
  final ValueNotifier<int>? refreshTrigger;
  final VoidCallback? onLibraryChanged;

  const ColoredImagesScreen({
    super.key,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
    this.studioPreferences,
    this.embeddedInShell = false,
    this.refreshTrigger,
    this.onLibraryChanged,
  });

  @override
  State<ColoredImagesScreen> createState() => _ColoredImagesScreenState();
}

class _ColoredImagesScreenState extends State<ColoredImagesScreen> {
  List<SavedArtwork> _artworks = [];
  final Map<String, Uint8List> _thumbs = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_loadArtworks);
    _loadArtworks();
  }

  @override
  void didUpdateWidget(covariant ColoredImagesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_loadArtworks);
      widget.refreshTrigger?.addListener(_loadArtworks);
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_loadArtworks);
    super.dispose();
  }

  Future<void> _loadArtworks() async {
    if (mounted) setState(() => _isLoading = true);
    final items = await widget.storageRepository.listArtworks();
    final thumbEntries = await Future.wait(
      items.map((item) async {
        final bytes = await widget.storageRepository.loadPreviewBytes(item);
        return bytes == null ? null : MapEntry(item.id, bytes);
      }),
    );
    final loadedThumbs = <String, Uint8List>{
      for (final entry in thumbEntries)
        if (entry != null) entry.key: entry.value,
    };
    if (!mounted) return;
    setState(() {
      _artworks = items;
      _thumbs
        ..clear()
        ..addAll(loadedThumbs);
      _isLoading = false;
    });
  }

  Future<void> _deleteArtwork(SavedArtwork artwork) async {
    final scheme = Theme.of(context).colorScheme;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete Creation?',
          style: Theme.of(ctx).textTheme.titleLarge,
        ),
        content: Text(
          'Remove "${artwork.title}" from your saved creations?',
          style: Theme.of(ctx).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.toolRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await widget.storageRepository.deleteArtwork(artwork.id);
    } catch (e) {
      debugPrint('Failed to delete artwork ${artwork.id}: $e');
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: 'Could not delete this creation.',
        type: ColoringSnackbarType.error,
      );
      return;
    }
    if (!mounted) return;
    ColoringSnackbar.show(
      context,
      message: 'Creation deleted.',
      type: ColoringSnackbarType.info,
    );
    await _loadArtworks();
    widget.onLibraryChanged?.call();
  }

  Future<void> _openArtwork(SavedArtwork artwork) async {
    await Navigator.push(
      context,
      DabbleMotion.route(
        (_) => SvgPaintScreen(
          template: ColoringTemplate(
            id: artwork.templateId,
            title: artwork.title,
            svgSource: artwork.svgSource,
            isAssetSvg: artwork.isAssetSvg,
          ),
          existingArtwork: artwork,
          storageRepository: widget.storageRepository,
          exportService: widget.exportService,
          shareService: widget.shareService,
          studioPreferences: widget.studioPreferences,
        ),
      ),
    );
    await _loadArtworks();
    widget.onLibraryChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ResponsiveBuilder(
      builder: (context, sizing) {
        final crossAxisCount = switch (sizing.deviceScreenType) {
          DeviceScreenType.desktop => 4,
          DeviceScreenType.tablet => 3,
          _ => 2,
        };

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
                'My creations',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              actions: [
                if (_artworks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${_artworks.length} saved',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            body: SafeArea(
              top: false,
              bottom: !widget.embeddedInShell,
              child: AnimatedSwitcher(
                duration: DabbleMotion.surfaceEnterDuration,
                child: _isLoading
                    ? Center(
                        key: const ValueKey('creations-loading'),
                        child: CircularProgressIndicator(color: scheme.primary),
                      )
                    : _artworks.isEmpty
                        ? Center(
                            key: const ValueKey('creations-empty'),
                            child: DabbleFadeSlideIn(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.palette_outlined,
                                      size: 60,
                                      color:
                                          scheme.primary.withValues(alpha: 0.45),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No Saved Creations Yet',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Pick any coloring page from the gallery and tap Save to see your finished art here.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : GridView.builder(
                            key: const ValueKey('creations-grid'),
                            padding: EdgeInsets.fromLTRB(
                              10,
                              10,
                              10,
                              widget.embeddedInShell ? 104 : 16,
                            ),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              childAspectRatio: 0.78,
                            ),
                            itemCount: _artworks.length,
                            itemBuilder: (_, index) {
                              final item = _artworks[index];
                              return DabbleFadeSlideIn(
                                delay: Duration(
                                  milliseconds: 35 * (index % 6),
                                ),
                                offsetY: 8.0,
                                duration: const Duration(milliseconds: 320),
                                child: IllustrationCardWidget(
                                  title: item.title,
                                  subtitle: 'Tap to resume',
                                  svgAssetPath:
                                      item.isAssetSvg ? item.svgSource : null,
                                  previewBytes: _thumbs[item.id],
                                  isColored: true,
                                  onTap: () => _openArtwork(item),
                                  onDelete: () => _deleteArtwork(item),
                                ),
                              );
                            },
                          ),
              ),
            ),
          ),
        );
      },
    );
  }
}
