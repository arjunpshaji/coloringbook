import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local-first persistence storing `{id}_fills.json`, `{id}_strokes.png`, and
/// `{id}_preview.png` inside the app documents directory (with a web fallback).
///
/// Enforces path containment within the storage directory, sanitizes IDs,
/// serializes index mutations, and uses atomic index writes.
class LocalArtworkStorageRepository implements ArtworkStorageRepository {
  static const String _indexFileName = 'artworks_index.json';
  static const String _webIndexKey = 'coloring_artworks_index';
  static const String _webBytesPrefix = 'coloring_artwork_bytes_';

  final Future<Directory> Function()? _storageDirOverride;
  Future<void> _mutationQueue = Future<void>.value();

  LocalArtworkStorageRepository({
    @visibleForTesting Future<Directory> Function()? storageDirOverride,
  }) : this._internal(storageDirOverride);

  LocalArtworkStorageRepository._internal(this._storageDirOverride);

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _mutationQueue = _mutationQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<Directory> _ensureStorageDir() async {
    if (_storageDirOverride != null) {
      final dir = await _storageDirOverride();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, AppConfig.artworkStorageDir));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Resolves [candidatePath] only if it stays strictly inside [storageDir].
  File? _resolveSafeFile(Directory storageDir, String candidatePath) {
    if (candidatePath.trim().isEmpty) return null;
    final baseCanonical = p.canonicalize(storageDir.path);
    final targetCanonical = p.canonicalize(candidatePath);
    if (!p.isWithin(baseCanonical, targetCanonical)) {
      debugPrint('Blocked unsafe storage path outside directory: $candidatePath');
      return null;
    }
    return File(targetCanonical);
  }

  List<SavedArtwork> _decodeIndexList(String raw) {
    if (raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final items = <SavedArtwork>[];
      for (final entry in decoded) {
        if (entry is Map) {
          try {
            items.add(SavedArtwork.fromJson(Map<String, dynamic>.from(entry)));
          } catch (e) {
            debugPrint('Skipping malformed artwork index entry: $e');
          }
        }
      }
      items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return items;
    } catch (e) {
      debugPrint('Failed to decode artwork index: $e');
      return [];
    }
  }

  Future<List<SavedArtwork>> _readIndex() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_webIndexKey);
      if (raw == null) return [];
      return _decodeIndexList(raw);
    }

    final dir = await _ensureStorageDir();
    final file = File(p.join(dir.path, _indexFileName));
    if (!await file.exists()) return [];
    final raw = await file.readAsString();
    return _decodeIndexList(raw);
  }

  Future<void> _writeIndex(List<SavedArtwork> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_webIndexKey, encoded);
      return;
    }
    final dir = await _ensureStorageDir();
    final target = File(p.join(dir.path, _indexFileName));
    final tempFile = File(p.join(dir.path, '$_indexFileName.tmp'));
    await tempFile.writeAsString(encoded, flush: true);
    await tempFile.rename(target.path);
  }

  Uint8List? _safeBase64Decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (e) {
      debugPrint('Failed to decode stored base64 bytes: $e');
      return null;
    }
  }

  @override
  Future<List<SavedArtwork>> listArtworks() => _readIndex();

  @override
  Future<SavedArtwork?> getLatestForTemplate(String templateId) async {
    final items = await _readIndex();
    for (final item in items) {
      if (item.templateId == templateId) return item;
    }
    return null;
  }

  @override
  Future<SavedArtwork> saveArtwork({
    required ColoringTemplate template,
    String? existingArtworkId,
    required Map<String, dynamic> drawingJson,
    Uint8List? strokeLayerPngBytes,
    required Uint8List previewPngBytes,
  }) =>
      _synchronized(() async {
        final rawId = existingArtworkId ??
            '${template.id}_${DateTime.now().millisecondsSinceEpoch}';
        final id = AppConfig.sanitizeIdentifier(
          rawId,
          fallback: 'artwork_${DateTime.now().millisecondsSinceEpoch}',
        );
        final now = DateTime.now();

        late final String fillsPath;
        String? strokesPath;
        late final String previewPath;

        if (kIsWeb) {
          final prefs = await SharedPreferences.getInstance();
          fillsPath = '$_webBytesPrefix${id}_fills';
          previewPath = '$_webBytesPrefix${id}_preview';
          await prefs.setString(fillsPath, jsonEncode(drawingJson));
          await prefs.setString(previewPath, base64Encode(previewPngBytes));
          if (strokeLayerPngBytes != null) {
            strokesPath = '$_webBytesPrefix${id}_strokes';
            await prefs.setString(strokesPath, base64Encode(strokeLayerPngBytes));
          } else {
            await prefs.remove('$_webBytesPrefix${id}_strokes');
          }
        } else {
          final dir = await _ensureStorageDir();
          fillsPath = p.join(dir.path, '${id}_fills.json');
          previewPath = p.join(dir.path, '${id}_preview.png');

          final fillsFile = _resolveSafeFile(dir, fillsPath);
          final previewFile = _resolveSafeFile(dir, previewPath);
          if (fillsFile == null || previewFile == null) {
            throw StateError('Invalid artwork storage path');
          }

          await fillsFile.writeAsString(jsonEncode(drawingJson), flush: true);
          await previewFile.writeAsBytes(previewPngBytes, flush: true);

          final strokeFile =
              _resolveSafeFile(dir, p.join(dir.path, '${id}_strokes.png'));
          if (strokeFile != null) {
            if (strokeLayerPngBytes != null) {
              strokesPath = strokeFile.path;
              await strokeFile.writeAsBytes(strokeLayerPngBytes, flush: true);
            } else if (await strokeFile.exists()) {
              await strokeFile.delete();
            }
          }
        }

        final saved = SavedArtwork(
          id: id,
          templateId: template.id,
          title: template.title,
          svgSource: template.svgSource,
          isAssetSvg: template.isAssetSvg,
          fillsJsonPath: fillsPath,
          strokeLayerPath: strokesPath,
          previewPngPath: previewPath,
          updatedAt: now,
        );

        final items = await _readIndex();
        items.removeWhere((e) => e.id == id);
        items.insert(0, saved);
        await _writeIndex(items);

        return saved;
      });

  @override
  Future<Map<String, dynamic>?> loadDrawingJson(SavedArtwork artwork) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(artwork.fillsJsonPath);
      if (raw == null) return null;
      try {
        final decoded = jsonDecode(raw);
        return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
      } catch (e) {
        debugPrint('Failed to decode drawing JSON: $e');
        return null;
      }
    }
    final dir = await _ensureStorageDir();
    final file = _resolveSafeFile(dir, artwork.fillsJsonPath);
    if (file == null || !await file.exists()) return null;
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (e) {
      debugPrint('Failed to read drawing JSON: $e');
      return null;
    }
  }

  @override
  Future<Uint8List?> loadStrokeLayerBytes(SavedArtwork artwork) async {
    final path = artwork.strokeLayerPath;
    if (path == null || path.isEmpty) return null;
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      return _safeBase64Decode(prefs.getString(path));
    }
    final dir = await _ensureStorageDir();
    final file = _resolveSafeFile(dir, path);
    if (file == null || !await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<Uint8List?> loadPreviewBytes(SavedArtwork artwork) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      return _safeBase64Decode(prefs.getString(artwork.previewPngPath));
    }
    final dir = await _ensureStorageDir();
    final file = _resolveSafeFile(dir, artwork.previewPngPath);
    if (file == null || !await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<void> deleteArtwork(String artworkId) => _synchronized(() async {
        final items = await _readIndex();
        final target = items.where((e) => e.id == artworkId).firstOrNull;
        items.removeWhere((e) => e.id == artworkId);
        await _writeIndex(items);

        if (target == null) return;
        if (kIsWeb) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(target.fillsJsonPath);
          await prefs.remove(target.previewPngPath);
          if (target.strokeLayerPath != null) {
            await prefs.remove(target.strokeLayerPath!);
          }
          return;
        }

        final dir = await _ensureStorageDir();
        for (final path in [
          target.fillsJsonPath,
          target.previewPngPath,
          if (target.strokeLayerPath != null) target.strokeLayerPath!,
        ]) {
          final file = _resolveSafeFile(dir, path);
          if (file != null && await file.exists()) {
            await file.delete();
          }
        }
      });
}
