import 'dart:io';

import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_artwork_storage_repository.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/models/svg_shape.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group('AppConfig & .env parsing', () {
    test('parseDotEnv parses comments, quotes, and ignores invalid keys', () {
      const raw = '''
# Comment line
APP_NAME="Color Studio Pro"
export WATERMARK_TEXT='My Studio'
invalid_key=ignored
CANVAS_MAX_ZOOM=5.5 # inline comment
''';
      final parsed = AppConfig.parseDotEnv(raw);
      expect(parsed['APP_NAME'], 'Color Studio Pro');
      expect(parsed['WATERMARK_TEXT'], 'My Studio');
      expect(parsed.containsKey('invalid_key'), isFalse);
      expect(parsed['CANVAS_MAX_ZOOM'], '5.5');
    });

    test('AppConfigValues clamps out-of-range numeric configuration', () {
      final cfg = AppConfigValues.fromMap({
        'CANVAS_MAX_ZOOM': '999',
        'UNDO_HISTORY_LIMIT': '1',
        'EXPORT_SIZE': '50000',
        'MAX_SVG_BYTES': '100',
        'ALLOWED_SVG_HOSTS': 'cdn.example.com, .assets.example.org',
      });

      expect(cfg.canvasMaxZoom, 10.0);
      expect(cfg.undoHistoryLimit, 10);
      expect(cfg.exportSize, 2048.0);
      expect(cfg.maxSvgBytes, 65536);
      expect(
        cfg.allowedSvgHosts,
        containsAll(['cdn.example.com', '.assets.example.org']),
      );
    });

    test('sanitizeIdentifier strips path traversal and unsafe characters', () {
      expect(AppConfig.sanitizeIdentifier('../../etc/passwd'), 'etc_passwd');
      expect(AppConfig.sanitizeIdentifier('   ...   '), 'artwork');
      expect(
        AppConfig.sanitizeIdentifier('penguin-01_test'),
        'penguin-01_test',
      );
    });

    test('validateRemoteSvgUri enforces HTTPS, SSRF blocks, and allowlist', () {
      expect(
        AppConfig.validateRemoteSvgUri(
          'http://cdn.example.com/a.svg',
          allowedHostsOverride: {'cdn.example.com'},
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://user:pass@cdn.example.com/a.svg',
          allowedHostsOverride: {'cdn.example.com'},
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://127.0.0.1/a.svg',
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://169.254.169.254/latest/meta-data',
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://localhost/a.svg',
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri('https://unlisted.example.com/a.svg'),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://cdn.example.com/pages/penguin.svg',
          allowedHostsOverride: {'cdn.example.com'},
        )?.host,
        'cdn.example.com',
      );
    });
  });

  group('SVG parser hardening', () {
    test('rejects DOCTYPE, ENTITY, and script tags', () {
      const entitySvg = '''
        <!DOCTYPE svg [<!ENTITY xxe "boom">]>
        <svg xmlns="http://www.w3.org/2000/svg"><path d="M0,0 L10,10 Z"/></svg>
      ''';
      expect(
        () => parseSvgIsolate(entitySvg),
        throwsA(isA<FormatException>()),
      );

      const scriptSvg = '''
        <svg xmlns="http://www.w3.org/2000/svg">
          <script>alert(1)</script>
          <path d="M0,0 L10,10 Z"/>
        </svg>
      ''';
      expect(
        () => parseSvgIsolate(scriptSvg),
        throwsA(isA<FormatException>()),
      );
    });

    test('enforces byte and shape limits and deduplicates IDs', () {
      const duplicateIdSvg = '''
        <svg xmlns="http://www.w3.org/2000/svg">
          <path id="dup" fill="#FFFFFF" d="M0,0 L10,0 L10,10 Z"/>
          <path id="dup" fill="#FFFFFF" d="M20,20 L30,20 L30,30 Z"/>
        </svg>
      ''';
      final shapes = parseSvgIsolate(duplicateIdSvg);
      expect(shapes.length, 2);
      expect(shapes[0].id, 'dup');
      expect(shapes[1].id, 'dup_1');

      expect(
        () => parseSvgIsolateWithLimits(
          const SvgParseRequest(
            svgString: duplicateIdSvg,
            maxBytes: 10000,
            maxShapes: 1,
          ),
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('LocalArtworkStorageRepository security', () {
    late Directory tempRoot;
    late Directory storageDir;
    late LocalArtworkStorageRepository repo;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('coloring_sec_test_');
      storageDir = Directory(p.join(tempRoot.path, 'coloring_artworks'));
      repo = LocalArtworkStorageRepository(
        storageDirOverride: () async => storageDir,
      );
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('sanitizes traversal IDs and blocks reading/deleting outside storage', () async {
      final outsideSecret = File(p.join(tempRoot.path, 'secret.txt'));
      await outsideSecret.writeAsString('do-not-touch');

      final saved = await repo.saveArtwork(
        template: const ColoringTemplate(
          id: '../../outside',
          title: 'Traversal Test',
          svgSource: 'assets/coloring_pages/penguin.svg',
        ),
        drawingJson: {'fillColors': {}},
        previewPngBytes: Uint8List.fromList([1, 2, 3, 4]),
      );

      expect(p.isWithin(storageDir.path, saved.fillsJsonPath), isTrue);
      expect(p.isWithin(storageDir.path, saved.previewPngPath), isTrue);

      final forged = SavedArtwork(
        id: 'forged',
        templateId: 'penguin',
        title: 'Forged',
        svgSource: 'assets/coloring_pages/penguin.svg',
        fillsJsonPath: outsideSecret.path,
        strokeLayerPath: outsideSecret.path,
        previewPngPath: outsideSecret.path,
        updatedAt: DateTime.now(),
      );

      expect(await repo.loadDrawingJson(forged), isNull);
      expect(await repo.loadStrokeLayerBytes(forged), isNull);
      expect(await repo.loadPreviewBytes(forged), isNull);
      expect(await outsideSecret.exists(), isTrue);
    });

    test('serializes concurrent saveArtwork calls without losing index entries', () async {
      await Future.wait([
        for (int i = 0; i < 5; i++)
          repo.saveArtwork(
            template: ColoringTemplate(
              id: 'tmpl_$i',
              title: 'Template $i',
              svgSource: 'assets/coloring_pages/penguin.svg',
            ),
            existingArtworkId: 'art_$i',
            drawingJson: {'fillColors': {}},
            previewPngBytes: Uint8List.fromList([i, i + 1]),
          ),
      ]);

      final items = await repo.listArtworks();
      expect(items.length, 5);
    });
  });
}
