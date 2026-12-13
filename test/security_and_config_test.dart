import 'dart:io';

import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/core/config/network_guard.dart';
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
        'ALLOW_UNLISTED_SVG_HOSTS': 'yes',
      });

      expect(cfg.canvasMaxZoom, 10.0);
      expect(cfg.undoHistoryLimit, 10);
      expect(cfg.exportSize, 2048.0);
      expect(cfg.maxSvgBytes, 65536);
      expect(cfg.allowUnlistedSvgHosts, isTrue);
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
          allowedHostsOverride: const {'cdn.example.com'},
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://user:pass@cdn.example.com/a.svg',
          allowedHostsOverride: const {'cdn.example.com'},
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://127.0.0.1/a.svg',
          allowedHostsOverride: const {'127.0.0.1'},
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://169.254.169.254/latest/meta-data',
          allowedHostsOverride: const {'169.254.169.254'},
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://localhost/a.svg',
          allowedHostsOverride: const {'localhost'},
          allowUnlistedOverride: true,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://unlisted.example.com/a.svg',
          allowedHostsOverride: const <String>{},
          allowUnlistedOverride: false,
        ),
        isNull,
      );
      expect(
        AppConfig.validateRemoteSvgUri(
          'https://cdn.example.com/pages/penguin.svg',
          allowedHostsOverride: const {'cdn.example.com'},
          allowUnlistedOverride: false,
        )?.host,
        'cdn.example.com',
      );
    });

    test('NetworkGuard blocks loopback and private IP resolutions', () async {
      expect(await NetworkGuard.isPublicDestination('127.0.0.1'), isFalse);
      expect(await NetworkGuard.isPublicDestination('localhost'), isFalse);
      expect(await NetworkGuard.isPublicDestination('192.168.1.1'), isFalse);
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

    test('skips empty paths before maxShapes and generates unique IDs', () {
      const svgWithEmptyAndOccupiedSuffix = '''
        <svg xmlns="http://www.w3.org/2000/svg">
          <path id="a_1" fill="#FFFFFF" d="M0,0 L10,0 L10,10 Z"/>
          <path id="a" fill="#FFFFFF" d="M20,20 L30,20 L30,30 Z"/>
          <path d=""/>
          <path id="a" fill="#FFFFFF" d="M40,40 L50,40 L50,50 Z"/>
        </svg>
      ''';
      final shapes = parseSvgIsolate(svgWithEmptyAndOccupiedSuffix);
      expect(shapes.length, 3);
      expect(shapes.map((s) => s.id).toSet().length, 3);
      expect(shapes.map((s) => s.id).toList(), ['a_1', 'a', 'a_2']);

      const oneDrawableAndEmpty = '''
        <svg xmlns="http://www.w3.org/2000/svg">
          <path id="only" fill="#FFFFFF" d="M0,0 L10,0 L10,10 Z"/>
          <path d=""/>
        </svg>
      ''';
      final single = parseSvgIsolateWithLimits(
        const SvgParseRequest(
          svgString: oneDrawableAndEmpty,
          maxBytes: 10000,
          maxShapes: 1,
        ),
      );
      expect(single.length, 1);

      expect(
        () => parseSvgIsolateWithLimits(
          const SvgParseRequest(
            svgString: svgWithEmptyAndOccupiedSuffix,
            maxBytes: 10000,
            maxShapes: 2,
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

    test('serializes concurrent saves across multiple instances on same directory', () async {
      final repo2 = LocalArtworkStorageRepository(
        storageDirOverride: () async => storageDir,
      );

      await Future.wait([
        for (int i = 0; i < 6; i++)
          (i.isEven ? repo : repo2).saveArtwork(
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
      expect(items.length, 6);
    });

    test('rejects mutations when index is corrupt without overwriting index', () async {
      await storageDir.create(recursive: true);
      final indexFile = File(p.join(storageDir.path, 'artworks_index.json'));
      const corruptPayload = '[{"id": "broken",}]';
      await indexFile.writeAsString(corruptPayload);

      await expectLater(
        () => repo.saveArtwork(
          template: const ColoringTemplate(
            id: 'penguin',
            title: 'Penguin',
            svgSource: 'assets/coloring_pages/penguin.svg',
          ),
          drawingJson: {'fillColors': {}},
          previewPngBytes: Uint8List.fromList([1, 2, 3]),
        ),
        throwsA(isA<FormatException>()),
      );

      await expectLater(
        () => repo.deleteArtwork('broken'),
        throwsA(isA<FormatException>()),
      );

      expect(await indexFile.readAsString(), corruptPayload);
    });

    test('keeps exact existing IDs distinct and preserves timestamp suffix on long IDs', () async {
      const templateA = ColoringTemplate(
        id: 'draft.v1',
        title: 'Draft Dot',
        svgSource: 'assets/coloring_pages/penguin.svg',
      );
      const templateB = ColoringTemplate(
        id: 'draft_v1',
        title: 'Draft Underscore',
        svgSource: 'assets/coloring_pages/penguin.svg',
      );

      await repo.saveArtwork(
        template: templateA,
        existingArtworkId: 'draft.v1',
        drawingJson: {'fillColors': {'a': 1}},
        previewPngBytes: Uint8List.fromList([1]),
      );
      await repo.saveArtwork(
        template: templateB,
        existingArtworkId: 'draft_v1',
        drawingJson: {'fillColors': {'b': 2}},
        previewPngBytes: Uint8List.fromList([2]),
      );

      // Updating draft.v1 must not overwrite draft_v1.
      await repo.saveArtwork(
        template: templateA,
        existingArtworkId: 'draft.v1',
        drawingJson: {'fillColors': {'a': 3}},
        previewPngBytes: Uint8List.fromList([3]),
      );

      final items = await repo.listArtworks();
      expect(items.length, 2);
      final dotItem = items.firstWhere((e) => e.id == 'draft.v1');
      final underItem = items.firstWhere((e) => e.id == 'draft_v1');
      expect((await repo.loadDrawingJson(dotItem))?['fillColors'], {'a': 3});
      expect((await repo.loadDrawingJson(underItem))?['fillColors'], {'b': 2});

      // Long template ID (> 96 chars) keeps unique timestamp suffix.
      final longTemplate = ColoringTemplate(
        id: 'x' * 100,
        title: 'Long ID',
        svgSource: 'assets/coloring_pages/penguin.svg',
      );
      final firstLong = await repo.saveArtwork(
        template: longTemplate,
        drawingJson: {'fillColors': {}},
        previewPngBytes: Uint8List.fromList([1]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final secondLong = await repo.saveArtwork(
        template: longTemplate,
        drawingJson: {'fillColors': {}},
        previewPngBytes: Uint8List.fromList([2]),
      );
      expect(firstLong.id, isNot(secondLong.id));
    });

    test('rejects whitespace-only index during mutations without overwriting', () async {
      await storageDir.create(recursive: true);
      final indexFile = File(p.join(storageDir.path, 'artworks_index.json'));
      const whitespacePayload = '   \n\t  ';
      await indexFile.writeAsString(whitespacePayload);

      await expectLater(
        () => repo.saveArtwork(
          template: const ColoringTemplate(
            id: 'penguin',
            title: 'Penguin',
            svgSource: 'assets/coloring_pages/penguin.svg',
          ),
          drawingJson: {'fillColors': {}},
          previewPngBytes: Uint8List.fromList([1, 2, 3]),
        ),
        throwsA(isA<FormatException>()),
      );

      await expectLater(
        () => repo.deleteArtwork('any_id'),
        throwsA(isA<FormatException>()),
      );

      expect(await indexFile.readAsString(), whitespacePayload);
    });

    test('detects stem collisions and reuses stems for web preference keys', () {
      final existingDot = SavedArtwork(
        id: 'draft.v1',
        templateId: 'penguin',
        title: 'Penguin',
        svgSource: 'assets/coloring_pages/penguin.svg',
        fillsJsonPath: 'coloring_artwork_bytes_draft_v1_fills',
        previewPngPath: 'coloring_artwork_bytes_draft_v1_preview',
        updatedAt: DateTime(2026),
      );

      // Re-saving the same web entry reuses its existing stem.
      final reusedStem = repo.allocateStorageStem(
        artworkId: 'draft.v1',
        existingItems: [existingDot],
        existingEntry: existingDot,
        isWebOverride: true,
      );
      expect(reusedStem, 'draft_v1');

      // Saving a distinct ID whose sanitized stem collides gets a unique suffix.
      final collidedStem = repo.allocateStorageStem(
        artworkId: 'draft_v1',
        existingItems: [existingDot],
        isWebOverride: true,
      );
      expect(collidedStem, 'draft_v1_1');
    });
  });
}
