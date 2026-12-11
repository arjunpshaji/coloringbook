import 'dart:convert';
import 'dart:io';

import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local-first persistence storing `{id}_fills.json`, `{id}_strokes.png`, and
/// `{id}_preview.png` inside the app documents directory (with a web fallback).
class LocalArtworkStorageRepository implements ArtworkStorageRepository {
  static const String _indexFileName = 'artworks_index.json';
  static const String _webIndexKey = 'coloring_artworks_index';
  static const String _webBytesPrefix = 'coloring_artwork_bytes_';

  Future<Directory> _ensureStorageDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, 'coloring_artworks'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<SavedArtwork>> _readIndex() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_webIndexKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SavedArtwork.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }

    final dir = await _ensureStorageDir();
    final file = File(p.join(dir.path, _indexFileName));
    if (!await file.exists()) return [];
    final raw = await file.readAsString();
    if (raw.trim().isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SavedArtwork.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<void> _writeIndex(List<SavedArtwork> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_webIndexKey, encoded);
      return;
    }
    final dir = await _ensureStorageDir();
    final file = File(p.join(dir.path, _indexFileName));
    await file.writeAsString(encoded);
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
  }) async {
    final id = existingArtworkId ??
        '${template.id}_${DateTime.now().millisecondsSinceEpoch}';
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

      await File(fillsPath).writeAsString(jsonEncode(drawingJson));
      await File(previewPath).writeAsBytes(previewPngBytes, flush: true);

      final strokeFile = File(p.join(dir.path, '${id}_strokes.png'));
      if (strokeLayerPngBytes != null) {
        strokesPath = strokeFile.path;
        await strokeFile.writeAsBytes(strokeLayerPngBytes, flush: true);
      } else if (await strokeFile.exists()) {
        await strokeFile.delete();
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
  }

  @override
  Future<Map<String, dynamic>?> loadDrawingJson(SavedArtwork artwork) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(artwork.fillsJsonPath);
      if (raw == null) return null;
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    }
    final file = File(artwork.fillsJsonPath);
    if (!await file.exists()) return null;
    final raw = await file.readAsString();
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  @override
  Future<Uint8List?> loadStrokeLayerBytes(SavedArtwork artwork) async {
    final path = artwork.strokeLayerPath;
    if (path == null || path.isEmpty) return null;
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(path);
      if (raw == null) return null;
      return base64Decode(raw);
    }
    final file = File(path);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<Uint8List?> loadPreviewBytes(SavedArtwork artwork) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(artwork.previewPngPath);
      if (raw == null) return null;
      return base64Decode(raw);
    }
    final file = File(artwork.previewPngPath);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<void> deleteArtwork(String artworkId) async {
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

    for (final path in [
      target.fillsJsonPath,
      target.previewPngPath,
      if (target.strokeLayerPath != null) target.strokeLayerPath!,
    ]) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
