import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Dabble Studio home hub with Continue Coloring resume card, Featured Page,
/// and Quick Start picks.
class HomeScreen extends StatefulWidget {
  final TemplateRepository templateRepository;
  final ArtworkStorageRepository storageRepository;
  final GalleryExportService exportService;
  final ShareService shareService;
  final StudioPreferences? studioPreferences;
  final bool embeddedInShell;
  final ValueNotifier<int>? refreshTrigger;
  final VoidCallback? onBrowseGallery;
  final VoidCallback? onLibraryChanged;

  const HomeScreen({
    super.key,
    required this.templateRepository,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
    this.studioPreferences,
    this.embeddedInShell = false,
    this.refreshTrigger,
    this.onBrowseGallery,
    this.onLibraryChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ColoringTemplate> _templates = [];
  List<SavedArtwork> _artworks = [];
  Set<String> _favoriteIds = {};
  Uint8List? _latestThumbBytes;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_loadHome);
    _loadHome();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_loadHome);
      widget.refreshTrigger?.addListener(_loadHome);
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_loadHome);
    super.dispose();
  }

  Future<void> _loadHome() async {
    if (mounted) setState(() => _isLoading = true);
    final templatesFuture = widget.templateRepository.getTemplates();
    final artworksFuture = widget.storageRepository.listArtworks();
    final favsFuture = widget.templateRepository.getFavoriteIds();

    final templates = await templatesFuture;
    final artworks = await artworksFuture;
    final favs = await favsFuture;

    Uint8List? latestBytes;
    if (artworks.isNotEmpty) {
      latestBytes =
          await widget.storageRepository.loadPreviewBytes(artworks.first);
    }

    if (!mounted) return;
    setState(() {
      _templates = templates;
      _artworks = artworks;
      _favoriteIds = favs;
      _latestThumbBytes = latestBytes;
      _isLoading = false;
    });
  }

  Future<void> _openTemplate(
    ColoringTemplate template, {
    SavedArtwork? existing,
  }) async {
    HapticFeedback.lightImpact();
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
    await _loadHome();
    widget.onLibraryChanged?.call();
  }

  Future<void> _openSavedArtwork(SavedArtwork artwork) async {
    final matchingTemplate = _templates
        .where((t) => t.id == artwork.templateId)
        .firstOrNull;
    final template = matchingTemplate ??
        ColoringTemplate(
          id: artwork.templateId,
          title: artwork.title,
          svgSource: artwork.svgSource,
          isAssetSvg: artwork.isAssetSvg,
        );
    await _openTemplate(template, existing: artwork);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final wellSurface =
        isDark ? AppColors.darkSurfaceContainerLow : AppColors.cardLight;
    final hairline =
        isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;

    final latestArtwork = _artworks.isNotEmpty ? _artworks.first : null;
    final starterTemplate = _templates.isNotEmpty ? _templates.first : null;
    final featuredTemplate = _templates.length > 2
        ? _templates[2]
        : (_templates.isNotEmpty ? _templates.first : null);
    final quickStarts = _templates.take(3).toList(growable: false);

    return Container(
      decoration: BoxDecoration(
        gradient:
            isDark ? AppColors.darkScreenGradient : AppColors.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: RefreshIndicator(
            color: scheme.primary,
            onRefresh: _loadHome,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                widget.embeddedInShell ? 104 : 28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.palette_rounded,
                              size: 20,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Dabble',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: cardSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: hairline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 14,
                                  color: scheme.secondary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${_artworks.length} saved',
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
                        ],
                      ),
                      const SizedBox(height: 20),
                      DabbleFadeSlideIn(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ready to color today',
                              style: Theme.of(context).textTheme.displaySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_templates.length} coloring pages · ${_favoriteIds.length} favorites',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_isLoading)
                        Container(
                          height: 140,
                          decoration: BoxDecoration(
                            color: cardSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: hairline),
                          ),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: scheme.primary,
                            ),
                          ),
                        )
                      else if (latestArtwork != null)
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 70),
                          child: DabblePressScale(
                            pressedScale: 0.98,
                            child: _ContinueColoringCard(
                              title: latestArtwork.title,
                              subtitle: 'Saved locally · Ready to resume',
                              badgeLabel: 'In progress',
                              buttonLabel: 'Resume page',
                              svgSource: latestArtwork.isAssetSvg
                                  ? latestArtwork.svgSource
                                  : null,
                              previewBytes: _latestThumbBytes,
                              cardSurface: cardSurface,
                              wellSurface: wellSurface,
                              hairline: hairline,
                              onAction: () => _openSavedArtwork(latestArtwork),
                            ),
                          ),
                        )
                      else if (starterTemplate != null)
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 70),
                          child: DabblePressScale(
                            pressedScale: 0.98,
                            child: _ContinueColoringCard(
                              title: starterTemplate.title,
                              subtitle:
                                  '${starterTemplate.categoryLabel} · ~${starterTemplate.estimatedMinutes}m',
                              badgeLabel: 'Starter page',
                              buttonLabel: 'Start coloring',
                              svgSource: starterTemplate.svgSource,
                              cardSurface: cardSurface,
                              wellSurface: wellSurface,
                              hairline: hairline,
                              onAction: () => _openTemplate(starterTemplate),
                            ),
                          ),
                        ),
                      if (featuredTemplate != null) ...[
                        const SizedBox(height: 24),
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 140),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Featured page',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ),
                                  if (widget.onBrowseGallery != null)
                                    TextButton(
                                      onPressed: widget.onBrowseGallery,
                                      child: const Text('See all'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              DabblePressScale(
                                pressedScale: 0.98,
                                child: Container(
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    color: cardSurface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: hairline),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () =>
                                          _openTemplate(featuredTemplate),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Container(
                                            height: 176,
                                            padding: const EdgeInsets.all(18),
                                            decoration: BoxDecoration(
                                              color: wellSurface,
                                              border: Border(
                                                bottom:
                                                    BorderSide(color: hairline),
                                              ),
                                            ),
                                            child: Center(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: AppColors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: SvgPicture.asset(
                                                  featuredTemplate.svgSource,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        featuredTemplate.title,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleMedium,
                                                      ),
                                                    ),
                                                    Text(
                                                      featuredTemplate
                                                          .difficulty,
                                                      style: TextStyle(
                                                        fontFamily: 'Inter',
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: scheme.secondary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (featuredTemplate
                                                    .description.isNotEmpty) ...[
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    featuredTemplate
                                                        .description,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium,
                                                  ),
                                                ],
                                              ],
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
                        ),
                      ],
                      if (quickStarts.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 210),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Quick start',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 10),
                              for (final item in quickStarts)
                                DabblePressScale(
                                  pressedScale: 0.98,
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: cardSurface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: hairline),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () => _openTemplate(item),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 44,
                                                height: 44,
                                                padding:
                                                    const EdgeInsets.all(5),
                                                decoration: BoxDecoration(
                                                  color: AppColors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: hairline,
                                                  ),
                                                ),
                                                child: SvgPicture.asset(
                                                  item.svgSource,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.title,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleMedium,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${item.estimatedMinutes}m · ${item.categoryLabel} collection',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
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
      ),
    );
  }
}

class _ContinueColoringCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badgeLabel;
  final String buttonLabel;
  final String? svgSource;
  final Uint8List? previewBytes;
  final Color cardSurface;
  final Color wellSurface;
  final Color hairline;
  final VoidCallback onAction;

  const _ContinueColoringCard({
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.buttonLabel,
    this.svgSource,
    this.previewBytes,
    required this.cardSurface,
    required this.wellSurface,
    required this.hairline,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: hairline),
                ),
                child: previewBytes != null
                    ? Image.memory(previewBytes!, fit: BoxFit.contain)
                    : (svgSource != null
                        ? SvgPicture.asset(svgSource!, fit: BoxFit.contain)
                        : Icon(Icons.brush_rounded, color: scheme.primary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: hairline),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.brush_rounded, size: 18),
              label: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
  }
}
