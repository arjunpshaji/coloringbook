import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/illustration_card_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_builder/responsive_builder.dart';

/// Displays the exported artwork PNG matching Stitch's Save artwork screen:
/// square preview card with "100% · Saved to studio" pill, completion headline,
/// export action card (Download, Share, Done), and Recently Saved grid.
class ColoredImagePreviewScreen extends ConsumerStatefulWidget {
  final SavedArtwork artwork;
  final Uint8List? previewBytes;
  final ArtworkStorageRepository? storageRepository;
  final GalleryExportService? exportService;
  final ShareService? shareService;
  final ValueChanged<SavedArtwork> onOpenArtwork;

  const ColoredImagePreviewScreen({
    super.key,
    required this.artwork,
    this.previewBytes,
    this.storageRepository,
    this.exportService,
    this.shareService,
    required this.onOpenArtwork,
  });

  @override
  ConsumerState<ColoredImagePreviewScreen> createState() =>
      _ColoredImagePreviewScreenState();
}

class _ColoredImagePreviewScreenState
    extends ConsumerState<ColoredImagePreviewScreen> {
  ArtworkStorageRepository get _storage =>
      widget.storageRepository ?? ref.read(storageRepositoryProvider);
  GalleryExportService get _exporter =>
      widget.exportService ?? ref.read(exportServiceProvider);
  ShareService get _sharer =>
      widget.shareService ?? ref.read(shareServiceProvider);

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
        ? _storage.loadPreviewBytes(widget.artwork)
        : Future<Uint8List?>.value(null);
    final artworksFuture = _storage.listArtworks();

    final loadedPreview = await previewFuture;
    if (mounted && loadedPreview != null) {
      setState(() => _previewBytes = loadedPreview);
    }

    final artworks = await artworksFuture;
    final thumbEntries = await Future.wait(
      artworks.map((item) async {
        final bytes = await _storage.loadPreviewBytes(item);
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
      final ok = await _exporter.savePngToGallery(
        pngBytes: bytes,
        fileName: 'coloring_$timestamp',
      );
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: ok
            ? 'Image saved to your device'
            : 'Could not save image to gallery',
        type: ok ? ColoringSnackbarType.success : ColoringSnackbarType.error,
      );
    } catch (e) {
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: 'Failed to export image',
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
      await _sharer.sharePng(
        pngBytes: bytes,
        fileName: 'coloring_${widget.artwork.id}',
        text: 'Check out my "${widget.artwork.title}" artwork!',
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (!mounted) return;
      ColoringSnackbar.show(
        context,
        message: 'Could not open share sheet',
        type: ColoringSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final hairline = ext.hairlineBorder;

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
          decoration: BoxDecoration(gradient: ext.screenGradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              centerTitle: true,
              backgroundColor: Colors.transparent,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: hairline),
              ),
              leading: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: cardSurface,
                      shape: BoxShape.circle,
                      border: Border.all(color: hairline),
                    ),
                    child: IconButton(
                      tooltip: 'Back to studio',
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(context)
                          .popUntil((route) => route.isFirst),
                    ),
                  ),
                ),
              ),
              title: Text(
                'Save artwork',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isDesktop ? 560 : 480,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DabbleFadeSlideIn(
                          child: Center(
                            child: Container(
                              width: 264,
                              height: 264,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: cardSurface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: hairline),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppColors.black.withValues(alpha: 0.06),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: ColoredBox(
                                        color: Colors.white,
                                        child: _previewBytes != null
                                            ? Image.memory(
                                                _previewBytes!,
                                                fit: BoxFit.contain,
                                              )
                                            : Center(
                                                child:
                                                    CircularProgressIndicator(
                                                  color: scheme.primary,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 10,
                                    right: 10,
                                    bottom: 10,
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: cardSurface.withValues(
                                            alpha: 0.94,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(color: hairline),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_rounded,
                                              size: 14,
                                              color: scheme.secondary,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              '100% · Saved to studio',
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                                color: scheme.onSurface,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 70),
                          child: Column(
                            children: [
                              Text(
                                'Saved to your studio',
                                textAlign: TextAlign.center,
                                style:
                                    Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Preserving pigment texture and crisp ink outlines for ${widget.artwork.title}.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: 1.0,
                                  minHeight: 6,
                                  backgroundColor: isDark
                                      ? AppColors.darkSurfaceContainerHigh
                                      : AppColors.surfaceContainer,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 140),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cardSurface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: hairline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        widget.artwork.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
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
                                        'PNG ready',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DabblePressScale(
                                        pressedScale: 0.95,
                                        child: OutlinedButton.icon(
                                          onPressed: _isDownloading
                                              ? null
                                              : _downloadImage,
                                          style: OutlinedButton.styleFrom(
                                            minimumSize:
                                                const Size.fromHeight(46),
                                          ),
                                          icon: const Icon(
                                            Icons.file_download_outlined,
                                            size: 18,
                                          ),
                                          label: Text(
                                            _isDownloading
                                                ? 'Saving...'
                                                : 'Download',
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: DabblePressScale(
                                        pressedScale: 0.95,
                                        child: Builder(
                                          builder: (btnContext) =>
                                              OutlinedButton.icon(
                                            onPressed: () =>
                                                _shareImage(btnContext),
                                            style: OutlinedButton.styleFrom(
                                              minimumSize:
                                                  const Size.fromHeight(46),
                                            ),
                                            icon: const Icon(
                                              Icons.share_outlined,
                                              size: 18,
                                            ),
                                            label: const Text('Share'),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                DabblePressScale(
                                  pressedScale: 0.96,
                                  child: ElevatedButton(
                                    onPressed: () => Navigator.of(context)
                                        .popUntil((route) => route.isFirst),
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    child: const Text('Done'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),
                        if (_recentArtworks.isNotEmpty) ...[
                          DabbleFadeSlideIn(
                            delay: const Duration(milliseconds: 210),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Recently saved',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                    ),
                                    if (_recentArtworks.length > 3)
                                      TextButton(
                                        onPressed: () => setState(
                                          () => _showAllColored =
                                              !_showAllColored,
                                        ),
                                        child: Text(
                                          _showAllColored
                                              ? 'Show less'
                                              : 'See all',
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
                                    crossAxisCount:
                                        isDesktop || isTablet ? 3 : 2,
                                    childAspectRatio: 0.8,
                                  ),
                                  itemCount: displayList.length,
                                  itemBuilder: (_, index) {
                                    final item = displayList[index];
                                    return IllustrationCardWidget(
                                      title: item.title,
                                      subtitle: 'Saved artwork',
                                      svgAssetPath: item.isAssetSvg
                                          ? item.svgSource
                                          : null,
                                      previewBytes: _recentThumbBytes[item.id],
                                      isColored: true,
                                      onTap: () => widget.onOpenArtwork(item),
                                    );
                                  },
                                ),
                              ],
                            ),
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
