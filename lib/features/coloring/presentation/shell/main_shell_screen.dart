import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/creations/colored_images_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/gallery_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/home/home_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Top-level 4-destination Dabble navigation shell (Home, Gallery, Creations, Settings).
class MainShellScreen extends StatefulWidget {
  final TemplateRepository templateRepository;
  final ArtworkStorageRepository storageRepository;
  final GalleryExportService exportService;
  final ShareService shareService;
  final StudioPreferences studioPreferences;

  const MainShellScreen({
    super.key,
    required this.templateRepository,
    required this.storageRepository,
    required this.exportService,
    required this.shareService,
    required this.studioPreferences,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  final ValueNotifier<int> _libraryVersion = ValueNotifier<int>(0);

  @override
  void dispose() {
    _libraryVersion.dispose();
    super.dispose();
  }

  void _notifyLibraryChanged() {
    _libraryVersion.value++;
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    widget.studioPreferences.triggerHaptic();
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final hairline =
        isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    final pages = [
      HomeScreen(
        templateRepository: widget.templateRepository,
        storageRepository: widget.storageRepository,
        exportService: widget.exportService,
        shareService: widget.shareService,
        studioPreferences: widget.studioPreferences,
        refreshTrigger: _libraryVersion,
        onBrowseGallery: () => _selectTab(1),
        onLibraryChanged: _notifyLibraryChanged,
      ),
      GalleryScreen(
        templateRepository: widget.templateRepository,
        storageRepository: widget.storageRepository,
        exportService: widget.exportService,
        shareService: widget.shareService,
        studioPreferences: widget.studioPreferences,
        embeddedInShell: true,
        refreshTrigger: _libraryVersion,
        onLibraryChanged: _notifyLibraryChanged,
      ),
      ColoredImagesScreen(
        storageRepository: widget.storageRepository,
        exportService: widget.exportService,
        shareService: widget.shareService,
        studioPreferences: widget.studioPreferences,
        embeddedInShell: true,
        refreshTrigger: _libraryVersion,
        onLibraryChanged: _notifyLibraryChanged,
      ),
      SettingsScreen(
        studioPreferences: widget.studioPreferences,
        templateRepository: widget.templateRepository,
        storageRepository: widget.storageRepository,
        refreshTrigger: _libraryVersion,
      ),
    ];

    final body = IndexedStack(index: _selectedIndex, children: pages);

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              backgroundColor: navBg,
              indicatorColor: scheme.primaryContainer,
              selectedIconTheme: IconThemeData(color: scheme.primary),
              selectedLabelTextStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
              unselectedLabelTextStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: Text('Home'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: Text('Gallery'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.collections_bookmark_outlined),
                  selectedIcon: Icon(Icons.collections_bookmark_rounded),
                  label: Text('Creations'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(Icons.tune_rounded),
                  label: Text('Settings'),
                ),
              ],
            ),
            VerticalDivider(width: 1, color: hairline),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          border: Border(top: BorderSide(color: hairline)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          backgroundColor: navBg,
          elevation: 0,
          indicatorColor: scheme.primaryContainer,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'Gallery',
            ),
            NavigationDestination(
              icon: Icon(Icons.collections_bookmark_outlined),
              selectedIcon: Icon(Icons.collections_bookmark_rounded),
              label: 'Creations',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
