import 'dart:io';

import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Native share bridge with concurrency guard, filename sanitization,
/// scoped temp-cache cleanup, and Android FileProvider channel.
class PlatformShareService implements ShareService {
  static final MethodChannel _androidShareChannel =
      MethodChannel(AppConfig.shareChannelName);
  static bool _isShareInProgress = false;

  Future<void> _cleanupStaleShareFiles(Directory shareDir) async {
    // Keep staged share files for 24 hours so deferred Android URI recipients still succeed.
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    await for (final entity in shareDir.list()) {
      if (entity is! File) continue;
      try {
        final stat = await entity.stat();
        if (stat.modified.isBefore(cutoff)) {
          await entity.delete();
        }
      } catch (_) {
        // Ignore cleanup errors on transient files.
      }
    }
  }

  @override
  Future<void> sharePng({
    required Uint8List pngBytes,
    required String fileName,
    String? text,
    Rect? sharePositionOrigin,
  }) async {
    if (_isShareInProgress) return;
    _isShareInProgress = true;

    try {
      final safeName = AppConfig.sanitizeIdentifier(fileName, fallback: 'artwork');

      if (kIsWeb) {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                pngBytes,
                mimeType: 'image/png',
                name: '$safeName.png',
              ),
            ],
            text: text,
            sharePositionOrigin: sharePositionOrigin,
          ),
        );
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final shareDir = Directory(p.join(tempDir.path, 'share'));
      if (!await shareDir.exists()) {
        await shareDir.create(recursive: true);
      } else {
        await _cleanupStaleShareFiles(shareDir);
      }

      final tempFile = File(p.join(shareDir.path, '${safeName}_share.png'));
      await tempFile.writeAsBytes(pngBytes, flush: true);

      if (Platform.isAndroid) {
        await _androidShareChannel.invokeMethod<void>('shareImage', {
          'path': tempFile.path,
          'text': text,
        });
        return;
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path)],
          text: text,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
    } finally {
      _isShareInProgress = false;
    }
  }
}
