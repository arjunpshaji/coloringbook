import 'dart:io';

import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Native share bridge with concurrency guard and Android FileProvider channel.
class PlatformShareService implements ShareService {
  static const MethodChannel _androidShareChannel =
      MethodChannel('com.coloringbook.app/share');
  static bool _isShareInProgress = false;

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
      if (kIsWeb) {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                pngBytes,
                mimeType: 'image/png',
                name: '$fileName.png',
              ),
            ],
            text: text,
            sharePositionOrigin: sharePositionOrigin,
          ),
        );
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final tempFile = File(p.join(tempDir.path, '${fileName}_share.png'));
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
