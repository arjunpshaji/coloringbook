import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/illustration_card_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_builder/responsive_builder.dart';

/// Displays all locally saved colored artworks ("My Creations") from Riverpod.
class ColoredImagesScreen extends ConsumerWidget {
  final bool embeddedInShell;

  const ColoredImagesScreen({
    super.key,
    this.embeddedInShell = false,
  });

  Future<void> _deleteArtwork(
    BuildContext context,
    WidgetRef ref,
    SavedArtwork artwork,
  ) async {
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
      await ref.read(artworksProvider.notifier).deleteArtwork(artwork.id);
    } catch (e) {
      debugPrint('Failed to delete artwork ${artwork.id}: $e');
      if (!context.mounted) return;
      ColoringSnackbar.show(
        context,
        message: 'Could not delete this creation.',
        type: ColoringSnackbarType.error,
      );
      return;
    }
    if (!context.mounted) return;
    ColoringSnackbar.show(
      context,
      message: 'Creation deleted.',
      type: ColoringSnackbarType.info,
    );
  }

  Future<void> _openArtwork(
    BuildContext context,
    WidgetRef ref,
    SavedArtwork artwork,
  ) async {
    ref.read(studioPreferencesProvider.notifier).triggerHaptic();
    await Navigator.push(
      context,
      DabbleMotion.route<void>(
        (_) => SvgPaintScreen(
          template: ColoringTemplate(
            id: artwork.templateId,
            title: artwork.title,
            svgSource: artwork.svgSource,
            isAssetSvg: artwork.isAssetSvg,
          ),
          existingArtwork: artwork,
        ),
      ),
    );
    await ref.read(artworksProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final artworksAsync = ref.watch(artworksProvider);
    final library = artworksAsync.value;
    final artworks = library?.artworks ?? const <SavedArtwork>[];
    final thumbs = library?.previews ?? const {};
    final isLoading = artworksAsync.isLoading && library == null;

    return ResponsiveBuilder(
      builder: (context, sizing) {
        final crossAxisCount = switch (sizing.deviceScreenType) {
          DeviceScreenType.desktop => 4,
          DeviceScreenType.tablet => 3,
          _ => 2,
        };

        return Container(
          decoration: BoxDecoration(gradient: ext.screenGradient),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(
                'My creations',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              actions: [
                if (artworks.isNotEmpty)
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
                          '${artworks.length} saved',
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
              bottom: !embeddedInShell,
              child: AnimatedSwitcher(
                duration: DabbleMotion.surfaceEnterDuration,
                child: isLoading
                    ? Center(
                        key: const ValueKey('creations-loading'),
                        child: CircularProgressIndicator(color: scheme.primary),
                      )
                    : artworks.isEmpty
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
                              embeddedInShell ? 104 : 16,
                            ),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              childAspectRatio: 0.78,
                            ),
                            itemCount: artworks.length,
                            itemBuilder: (_, index) {
                              final item = artworks[index];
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
                                  previewBytes: thumbs[item.id],
                                  isColored: true,
                                  onTap: () => _openArtwork(context, ref, item),
                                  onDelete: () =>
                                      _deleteArtwork(context, ref, item),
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
