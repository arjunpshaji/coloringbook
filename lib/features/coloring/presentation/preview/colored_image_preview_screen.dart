import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/illustration_card_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_builder/responsive_builder.dart';

/// Displays the exported 2048x2048 artwork PNG with Download, Share, Done,
/// and a Recently Saved grid styled in Dabble — Mulberry Press.
class ColoredImagePreviewScreen extends StatefulWidget {
  final SavedArtwork artwork;
  final Uint8List? previewBytes;
  final ArtworkStorageRepository storageRepository;
  final GalleryExportService exportService;
  final ShareService shareService;
  final StudioPreferences? studioPreferences;
  final ValueChanged<SavedArtwork> onOpenArtwork;

  const ColoredImagePreviewScreen({
    super.key,
    required this.artwork,
    this.previewBytes,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
    this.studioPreferences,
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline =
        isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;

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
          decoration: BoxDecoration(
            gradient: isDark
                ? AppColors.darkScreenGradient
                : AppColors.screenGradient,
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Back to gallery',
                icon: const Icon(Icons.close_rounded),
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
              ),
              title: Text(
                'Save artwork',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: scheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Preview saved',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isDesktop ? 620 : 720,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.artwork.title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'High-resolution export ready to download or share.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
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
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: hairline),
                                ),
                                child: _previewBytes != null
                                    ? Image.memory(
                                        _previewBytes!,
                                        fit: BoxFit.contain,
                                      )
                                    : Center(
                                        child: CircularProgressIndicator(
                                          color: scheme.primary,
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
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                icon: const Icon(
                                  Icons.file_download_outlined,
                                  size: 20,
                                ),
                                label: Text(
                                  _isDownloading ? 'Saving...' : 'Download',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Builder(
                                builder: (btnContext) => OutlinedButton.icon(
                                  onPressed: () => _shareImage(btnContext),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                  icon: const Icon(Icons.share_outlined,
                                      size: 20),
                                  label: const Text('Share'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context)
                              .popUntil((route) => route.isFirst),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: const Text('Done'),
                        ),
                        const SizedBox(height: 28),
                        if (_recentArtworks.isNotEmpty) ...[
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Recently saved',
                                  style:
                                      Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              if (_recentArtworks.length > 3)
                                TextButton(
                                  onPressed: () => setState(
                                    () => _showAllColored = !_showAllColored,
                                  ),
                                  child: Text(
                                    _showAllColored ? 'Show less' : 'See all',
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: isDesktop || isTablet ? 3 : 2,
                              childAspectRatio: 0.8,
                            ),
                            itemCount: displayList.length,
                            itemBuilder: (_, index) {
                              final item = displayList[index];
                              return IllustrationCardWidget(
                                title: item.title,
                                subtitle: 'Saved artwork',
                                svgAssetPath:
                                    item.isAssetSvg ? item.svgSource : null,
                                previewBytes: _recentThumbBytes[item.id],
                                isColored: true,
                                onTap: () => widget.onOpenArtwork(item),
                              );
                            },
                          ),
                        ],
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
