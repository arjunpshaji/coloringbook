import 'dart:io';

import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';

/// Saves exported artwork PNG bytes to the device photo gallery on mobile or
/// downloads via FileSaver on web and desktop platforms.
class PlatformExportService implements GalleryExportService {
  @override
  Future<bool> savePngToGallery({
    required Uint8List pngBytes,
    required String fileName,
  }) async {
    final safeName = AppConfig.sanitizeIdentifier(fileName, fallback: 'artwork');

    if (!kIsWeb && (Platform.isIOS || Platform.isAndroid)) {
      final result = await ImageGallerySaverPlus.saveImage(
        pngBytes,
        quality: 100,
        name: safeName,
      );
      if (result is Map) {
        return result['isSuccess'] == true;
      }
      return false;
    }

    await FileSaver.instance.saveFile(
      name: safeName,
      bytes: pngBytes,
      fileExtension: 'png',
      mimeType: MimeType.png,
    );
    return true;
  }
}
