import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:material_ui/material_ui.dart';

/// Dabble studio settings for haptics, theme appearance, paper grain, and local storage info.
class SettingsScreen extends StatefulWidget {
  final StudioPreferences studioPreferences;
  final TemplateRepository templateRepository;
  final ArtworkStorageRepository storageRepository;
  final bool embeddedInShell;
  final ValueNotifier<int>? refreshTrigger;

  const SettingsScreen({
    super.key,
    required this.studioPreferences,
    required this.templateRepository,
    required this.storageRepository,
    this.embeddedInShell = false,
    this.refreshTrigger,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _templateCount = 0;
  int _artworkCount = 0;
  int _favoriteCount = 0;

  @override
  void initState() {
    super.initState();
    widget.refreshTrigger?.addListener(_loadCounts);
    _loadCounts();
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_loadCounts);
      widget.refreshTrigger?.addListener(_loadCounts);
    }
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_loadCounts);
    super.dispose();
  }

  Future<void> _loadCounts() async {
    final templates = await widget.templateRepository.getTemplates();
    final artworks = await widget.storageRepository.listArtworks();
    final favs = await widget.templateRepository.getFavoriteIds();
    if (!mounted) return;
    setState(() {
      _templateCount = templates.length;
      _artworkCount = artworks.length;
      _favoriteCount = favs.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final hairline =
        isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;

    return Container(
      decoration: BoxDecoration(
        gradient:
            isDark ? AppColors.darkScreenGradient : AppColors.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'Studio settings',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        body: SafeArea(
          top: false,
          child: AnimatedBuilder(
            animation: widget.studioPreferences,
            builder: (context, _) {
              final prefs = widget.studioPreferences;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  widget.embeddedInShell ? 104 : 28,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DabbleFadeSlideIn(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cardSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: hairline),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.palette_rounded,
                                    color: scheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Dabble Studio',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$_templateCount pages · $_artworkCount saved · $_favoriteCount favorites',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.secondaryContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Local',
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
                          ),
                        ),
                        const SizedBox(height: 22),
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 70),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Canvas & tools',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 10),
                              Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: cardSurface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: hairline),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: Column(
                                    children: [
                                      SwitchListTile.adaptive(
                                        value: prefs.hapticEnabled,
                                        onChanged: (val) =>
                                            prefs.setHapticEnabled(val),
                                        activeThumbColor: scheme.primary,
                                        title: Text(
                                          'Haptic brush feedback',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        subtitle: Text(
                                          'Subtle tap when switching tools or pigments',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                      Divider(height: 1, color: hairline),
                                      SwitchListTile.adaptive(
                                        value: prefs.darkMode,
                                        onChanged: (val) =>
                                            prefs.setDarkMode(val),
                                        activeThumbColor: scheme.primary,
                                        title: Text(
                                          'Dark studio theme',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        subtitle: Text(
                                          'Dim surrounding app chrome around the canvas',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        DabbleFadeSlideIn(
                          delay: const Duration(milliseconds: 140),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Paper & storage',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: cardSurface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: hairline),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Paper grain',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Sets the warm surface tone behind your coloring page.',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: PaperGrain.values.map((grain) {
                                        final selected =
                                            prefs.paperGrain == grain;
                                        return ChoiceChip(
                                          label: Text(grain.label),
                                          selected: selected,
                                          onSelected: (_) =>
                                              prefs.setPaperGrain(grain),
                                          selectedColor: scheme.primary,
                                          backgroundColor: isDark
                                              ? AppColors
                                                  .darkSurfaceContainerLow
                                              : AppColors.cardLight,
                                          labelStyle: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: selected
                                                ? scheme.onPrimary
                                                : scheme.onSurface,
                                          ),
                                          side: BorderSide(
                                            color: selected
                                                ? scheme.primary
                                                : hairline,
                                          ),
                                          shape: const StadiumBorder(),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 14),
                                    Divider(height: 1, color: hairline),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.folder_outlined,
                                          size: 20,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Artworks are stored locally on your device in high resolution.',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
