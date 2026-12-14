import 'dart:typed_data';

import 'package:coloring_book_app/core/theme/app_colors.dart';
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

  const ColoredImagesScreen({
    super.key,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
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
    _loadArtworks();
  }

  Future<void> _loadArtworks() async {
    setState(() => _isLoading = true);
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
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Creation?',
          style: TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Remove "${artwork.title}" from your saved creations?',
          style: const TextStyle(fontFamily: 'Inter'),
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
  }

  Future<void> _openArtwork(SavedArtwork artwork) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SvgPaintScreen(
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
        ),
      ),
    );
    await _loadArtworks();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, sizing) {
        final crossAxisCount = switch (sizing.deviceScreenType) {
          DeviceScreenType.desktop => 4,
          DeviceScreenType.tablet => 3,
          _ => 2,
        };

        return Container(
          decoration: const BoxDecoration(gradient: AppColors.screenGradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'My ',
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 22,
                        fontWeight: FontWeight.w300,
                        color: AppColors.primary,
                      ),
                    ),
                    TextSpan(
                      text: 'Creations',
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
            ),
            body: SafeArea(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _artworks.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.palette_outlined,
                                  size: 64,
                                  color: AppColors.primary.withValues(alpha: 0.4),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No Saved Creations Yet',
                                  style: TextStyle(
                                    fontFamily: 'Fredoka',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textHighEmphasisLight,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Pick any coloring page from the gallery and tap Save to see your finished art here!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14,
                                    color: AppColors.textGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: _artworks.length,
                          itemBuilder: (_, index) {
                            final item = _artworks[index];
                            return IllustrationCardWidget(
                              title: item.title,
                              svgAssetPath:
                                  item.isAssetSvg ? item.svgSource : null,
                              previewBytes: _thumbs[item.id],
                              isColored: true,
                              onTap: () => _openArtwork(item),
                              onDelete: () => _deleteArtwork(item),
                            );
                          },
                        ),
            ),
          ),
        );
      },
    );
  }
}
