import 'dart:typed_data';
import 'dart:ui';

import 'package:coloring_book_app/features/coloring/domain/models/coloring_tag.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';

/// Repository for browsing coloring templates, tags, and favorites.
abstract class TemplateRepository {
  Future<List<ColoringTag>> getTags();
  Future<List<ColoringTemplate>> getTemplates({List<int>? tagIds});
  Future<Set<String>> getFavoriteIds();
  Future<Set<String>> toggleFavorite(String templateId);
}

/// Repository for local-first artwork persistence (fills JSON, stroke layer PNG, preview PNG).
abstract class ArtworkStorageRepository {
  Future<List<SavedArtwork>> listArtworks();
  Future<SavedArtwork?> getLatestForTemplate(String templateId);
  Future<SavedArtwork> saveArtwork({
    required ColoringTemplate template,
    String? existingArtworkId,
    required Map<String, dynamic> drawingJson,
    Uint8List? strokeLayerPngBytes,
    required Uint8List previewPngBytes,
  });
  Future<Map<String, dynamic>?> loadDrawingJson(SavedArtwork artwork);
  Future<Uint8List?> loadStrokeLayerBytes(SavedArtwork artwork);
  Future<Uint8List?> loadPreviewBytes(SavedArtwork artwork);
  Future<void> deleteArtwork(String artworkId);
}

/// Exports rendered PNG bytes to the device photo gallery or file system.
abstract class GalleryExportService {
  Future<bool> savePngToGallery({
    required Uint8List pngBytes,
    required String fileName,
  });
}

/// Shares rendered artwork PNGs using native platform share sheets.
abstract class ShareService {
  Future<void> sharePng({
    required Uint8List pngBytes,
    required String fileName,
    String? text,
    Rect? sharePositionOrigin,
  });
}
