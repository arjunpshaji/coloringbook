import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/core/theme/app_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_artwork_storage_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_template_repository.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_export_service.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_share_service.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/gallery_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ColoringBookApp());
}

/// Standalone SVG vector-region coloring book application.
class ColoringBookApp extends StatelessWidget {
  const ColoringBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    final templateRepository = LocalTemplateRepository();
    final storageRepository = LocalArtworkStorageRepository();
    final exportService = PlatformExportService();
    final shareService = PlatformShareService();

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: GalleryScreen(
        templateRepository: templateRepository,
        storageRepository: storageRepository,
        exportService: exportService,
        shareService: shareService,
      ),
    );
  }
}
