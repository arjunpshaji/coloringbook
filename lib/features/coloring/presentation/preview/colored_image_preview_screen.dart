import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/illustration_card_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:responsive_builder/responsive_builder.dart';

/// Displays the exported 2048x2048 artwork PNG with Download, Share, and a
/// Recently Saved Images grid.
class ColoredImagePreviewScreen extends StatefulWidget {
  final SavedArtwork artwork;
  final Uint8List? previewBytes;
  final ArtworkStorageRepository storageRepository;
  final GalleryExportService exportService;
  final ShareService shareService;
  final ValueChanged<SavedArtwork> onOpenArtwork;

  const ColoredImagePreviewScreen({
    super.key,
    required this.artwork,
    this.previewBytes,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
    required this.onOpenArtwork,
  });

  @override
  State<ColoredImagePreviewScreen> createState() =>
      _ColoredImagePreviewScreenState();
}

class _ColoredImagePreviewScreenState extends State<ColoredImagePreviewScreen> {
  Uint8List? _previewBytes;
  List<SavedArtwork> _recentArtworks = [];
  final Map<String, Uint8List> _recentThumbBytes = {};
  bool _showAllColored = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    _previewBytes = widget.previewBytes;
    _loadData();
  }

  Future<void> _loadData() async {
    final previewFuture = _previewBytes == null
        ? widget.storageRepository.loadPreviewBytes(widget.artwork)
        : Future<Uint8List?>.value(null);
    final artworksFuture = widget.storageRepository.listArtworks();

    final loadedPreview = await previewFuture;
    if (mounted && loadedPreview != null) {
      setState(() => _previewBytes = loadedPreview);
    }

    final artworks = await artworksFuture;
    final thumbEntries = await Future.wait(
      artworks.map((item) async {
        final bytes = await widget.storageRepository.loadPreviewBytes(item);
        return bytes == null ? null : MapEntry(item.id, bytes);
      }),
    );
    final thumbs = <String, Uint8List>{
      for (final entry in thumbEntries)
        if (entry != null) entry.key: entry.value,
    };

    if (mounted) {
      setState(() {
        _recentArtworks = artworks;
        _recentThumbBytes
          ..clear()
          ..addAll(thumbs);
      });
    }
  }

  Future<void> _downloadImage() async {
    final bytes = _previewBytes;
    if (bytes == null || _isDownloading) return;
    setState(() => _isDownloading = true);

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final ok = await widget.exportService.savePngToGallery(
        pngBytes: bytes,
        fileName: 'coloring_$timestamp',
      );
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: ok
            ? 'Image saved to your device!'
            : 'Could not save image to gallery.',
        type: ok ? ColoringSnackbarType.success : ColoringSnackbarType.error,
      );
    } catch (e) {
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: 'Failed to export image.',
        type: ColoringSnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _shareImage(BuildContext btnContext) async {
    final bytes = _previewBytes;
    if (bytes == null) return;
    final box = btnContext.findRenderObject() as RenderBox?;
    final origin =
        box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

    try {
      await widget.shareService.sharePng(
        pngBytes: bytes,
        fileName: 'coloring_${widget.artwork.id}',
        text: 'Check out my "${widget.artwork.title}" artwork!',
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: 'Could not open share sheet.',
        type: ColoringSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, sizing) {
        final isDesktop =
            sizing.deviceScreenType == DeviceScreenType.desktop;
        final isTablet =
            sizing.deviceScreenType == DeviceScreenType.tablet;
        final displayList = _showAllColored
            ? _recentArtworks
            : _recentArtworks.take(3).toList();

        return Container(
          decoration: const BoxDecoration(gradient: AppColors.screenGradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
              ),
              title: RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'Colored ',
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 22,
                        fontWeight: FontWeight.w300,
                        color: AppColors.primary,
                      ),
                    ),
                    TextSpan(
                      text: 'Image Saved',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isDesktop ? 600 : double.infinity,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: FractionallySizedBox(
                            widthFactor: isDesktop
                                ? 1.0
                                : isTablet
                                    ? 0.65
                                    : 1.0,
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.primary),
                                ),
                                child: _previewBytes != null
                                    ? Image.memory(
                                        _previewBytes!,
                                        fit: BoxFit.contain,
                                      )
                                    : const Center(
                                        child: CircularProgressIndicator(
                                          color: AppColors.primary,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed:
                                    _isDownloading ? null : _downloadImage,
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(50),
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.file_download_outlined,
                                  size: 20,
                                ),
                                label: Text(
                                  _isDownloading ? 'Saving...' : 'Download',
                                  style: const TextStyle(
                                    fontFamily: 'Fredoka',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Builder(
                                builder: (btnContext) => ElevatedButton.icon(
                                  onPressed: () => _shareImage(btnContext),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(50),
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.share, size: 20),
                                  label: const Text(
                                    'Share',
                                    style: TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (_recentArtworks.isNotEmpty) ...[
                          const Text(
                            'Recently Saved Images',
                            style: TextStyle(
                              fontFamily: 'Fredoka',
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: isDesktop
                                  ? 3
                                  : isTablet
                                      ? 3
                                      : 2,
                              childAspectRatio: 0.85,
                            ),
                            itemCount: displayList.length,
                            itemBuilder: (_, index) {
                              final item = displayList[index];
                              return IllustrationCardWidget(
                                title: item.title,
                                svgAssetPath:
                                    item.isAssetSvg ? item.svgSource : null,
                                previewBytes: _recentThumbBytes[item.id],
                                isColored: true,
                                onTap: () => widget.onOpenArtwork(item),
                              );
                            },
                          ),
                          if (_recentArtworks.length > 3)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Center(
                                child: OutlinedButton(
                                  onPressed: () => setState(
                                    () => _showAllColored = !_showAllColored,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    minimumSize: const Size(170, 46),
                                  ),
                                  child: Text(
                                    _showAllColored
                                        ? 'Show Less'
                                        : 'Show More',
                                    style: const TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 15,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
