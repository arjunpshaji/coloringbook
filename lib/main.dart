import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/core/theme/app_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_artwork_storage_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_template_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_export_service.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_share_service.dart';
import 'package:coloring_book_app/features/coloring/presentation/shell/main_shell_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ColoringBookApp());
}

/// Standalone SVG vector-region coloring book application styled with Dabble.
class ColoringBookApp extends StatefulWidget {
  const ColoringBookApp({super.key});

  @override
  State<ColoringBookApp> createState() => _ColoringBookAppState();
}

class _ColoringBookAppState extends State<ColoringBookApp> {
  final LocalTemplateRepository _templateRepository = LocalTemplateRepository();
  final LocalArtworkStorageRepository _storageRepository =
      LocalArtworkStorageRepository();
  final PlatformExportService _exportService = PlatformExportService();
  final PlatformShareService _shareService = PlatformShareService();
  final StudioPreferences _studioPreferences = StudioPreferences();

  @override
  void initState() {
    super.initState();
    _studioPreferences.load();
  }

  @override
  void dispose() {
    _studioPreferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _studioPreferences,
      builder: (context, _) => MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode:
            _studioPreferences.darkMode ? ThemeMode.dark : ThemeMode.light,
        home: MainShellScreen(
          templateRepository: _templateRepository,
          storageRepository: _storageRepository,
          exportService: _exportService,
          shareService: _shareService,
          studioPreferences: _studioPreferences,
        ),
      ),
    );
  }
}
