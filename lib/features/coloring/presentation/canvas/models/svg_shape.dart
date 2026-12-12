import 'dart:convert';
import 'dart:math' as math;

import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xml/xml.dart';

/// Base class for undo/redo actions on the coloring canvas.
abstract class CanvasAction {}

/// Undo/redo entry covering all auto-split segments of a single gesture.
class StrokeAction extends CanvasAction {
  final String shapeId;
  final List<Stroke> strokes;

  StrokeAction({required this.shapeId, required Stroke stroke})
      : strokes = <Stroke>[stroke];

  Stroke get stroke => strokes.first;
}

/// Undo/redo entry for a bucket fill that also clears strokes in the region.
class FillAction extends CanvasAction {
  final String shapeId;
  final Color oldColor;
  final Color newColor;
  final List<Stroke> clearedStrokes;
  final bool hidBaseLayer;

  FillAction({
    required this.shapeId,
    required this.oldColor,
    required this.newColor,
    this.clearedStrokes = const [],
    this.hidBaseLayer = false,
  });
}

/// A single vector stroke inside a shape region.
class Stroke {
  final List<Offset> points;
  final Color color;
  final double width;
  final String toolType;

  Stroke({
    required this.points,
    required this.color,
    required this.width,
    this.toolType = 'normal',
  });
}

/// Parsed SVG region ready for painting and hit-testing.
class SvgShape {
  final String id;
  final String pathData;
  final bool isOutline;
  final Color baseColor;
  final Color? strokeColor;
  final double strokeWidth;
  final Path parsedPath;
  final Rect bounds;

  SvgShape({
    required this.id,
    required this.pathData,
    this.isOutline = false,
    this.baseColor = Colors.white,
    this.strokeColor,
    this.strokeWidth = 0.0,
    required this.parsedPath,
    required this.bounds,
  });
}

/// Plain-data DTO returned by [parseSvgIsolate] so it crosses SendPort safely.
class RawSvgShape {
  final String id;
  final String pathData;
  final bool isOutline;
  final int baseColorValue;
  final int? strokeColorValue;
  final double strokeWidth;

  const RawSvgShape({
    required this.id,
    required this.pathData,
    required this.isOutline,
    required this.baseColorValue,
    this.strokeColorValue,
    this.strokeWidth = 0.0,
  });
}

/// Parameters for isolate-safe SVG parsing with configurable bounds.
class SvgParseRequest {
  final String svgString;
  final int maxBytes;
  final int maxShapes;

  const SvgParseRequest({
    required this.svgString,
    required this.maxBytes,
    required this.maxShapes,
  });
}

final RegExp _cssRuleRegex = RegExp(r'([^{}]+)\{([^}]*)\}');
final RegExp _cssDeclRegex = RegExp(r'([a-zA-Z-]+)\s*:\s*([^;]+)');
final RegExp _whitespaceRegex = RegExp(r'\s+');
final RegExp _pxSuffixRegex = RegExp(r'px$', caseSensitive: false);
final RegExp _unsafeSvgPattern = RegExp(
  r'<!doctype|<!entity|<\s*script\b|javascript\s*:',
  caseSensitive: false,
);

int _parseSvgColorValue(String colorStr, {int fallback = 0xFFFFFFFF}) {
  final normalized = colorStr.trim().toLowerCase();
  if (normalized.isEmpty || normalized == 'none') return 0x00000000;
  switch (normalized) {
    case 'black':
      return 0xFF000000;
    case 'white':
      return 0xFFFFFFFF;
  }
  if (normalized.startsWith('#')) {
    String hex = normalized.substring(1);
    if (hex.length == 3) {
      hex = '${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    }
    if (hex.length == 6) {
      return int.tryParse('FF$hex', radix: 16) ?? fallback;
    }
    if (hex.length == 8) {
      return int.tryParse(hex, radix: 16) ?? fallback;
    }
  }
  return fallback;
}

double _parseStrokeWidth(String? raw) {
  if (raw == null || raw.trim().isEmpty) return 0.0;
  final cleaned = raw.trim().replaceAll(_pxSuffixRegex, '');
  final parsed = double.tryParse(cleaned);
  if (parsed == null || !parsed.isFinite || parsed < 0) return 0.0;
  return math.min(parsed, 200.0);
}

/// Parses SVG XML and CSS `<style>` rules in a background isolate with size
/// and complexity limits.
List<RawSvgShape> parseSvgIsolate(String svgString) => parseSvgIsolateWithLimits(
      SvgParseRequest(
        svgString: svgString,
        maxBytes: AppConfig.maxSvgBytes,
        maxShapes: AppConfig.maxSvgShapes,
      ),
    );

/// Isolate-safe SVG parser enforcing [SvgParseRequest.maxBytes] and
/// [SvgParseRequest.maxShapes] and rejecting entity/script constructs.
List<RawSvgShape> parseSvgIsolateWithLimits(SvgParseRequest request) {
  final svgString = request.svgString;
  if (utf8.encode(svgString).length > request.maxBytes) {
    throw FormatException(
      'SVG payload exceeds ${request.maxBytes} byte limit.',
    );
  }
  if (_unsafeSvgPattern.hasMatch(svgString)) {
    throw const FormatException('SVG contains disallowed XML/script content.');
  }

  final document = XmlDocument.parse(svgString);

  // Merge CSS class rules (supporting comma-separated selectors like `.st0, .st1 { fill: #fff; }`).
  final Map<String, Map<String, String>> classProps = {};
  for (final styleEl in document.findAllElements('style')) {
    for (final ruleMatch in _cssRuleRegex.allMatches(styleEl.innerText)) {
      final selectorGroup = ruleMatch.group(1) ?? '';
      final body = ruleMatch.group(2) ?? '';
      final props = <String, String>{};
      for (final decl in _cssDeclRegex.allMatches(body)) {
        final key = decl.group(1)?.trim().toLowerCase();
        final value = decl.group(2)?.trim();
        if (key != null && value != null && value.isNotEmpty) {
          props[key] = value;
        }
      }
      if (props.isEmpty) continue;

      for (final rawSelector in selectorGroup.split(',')) {
        final trimmed = rawSelector.trim();
        if (trimmed.startsWith('.')) {
          final cls = trimmed.substring(1).trim();
          if (cls.isNotEmpty) {
            classProps.putIfAbsent(cls, () => {}).addAll(props);
          }
        }
      }
    }
  }

  final shapes = <RawSvgShape>[];
  final seenIds = <String>{};
  int pathIndex = 0;

  for (final element in document.findAllElements('path')) {
    final d = element.getAttribute('d') ?? '';
    if (d.trim().isEmpty) {
      pathIndex++;
      continue;
    }

    if (shapes.length >= request.maxShapes) {
      throw FormatException(
        'SVG exceeds maximum shape count (${request.maxShapes}).',
      );
    }

    String? id = element.getAttribute('id')?.trim();
    if (id == null || id.isEmpty) {
      final parentId = element.parent?.getAttribute('id')?.trim();
      id = parentId != null && parentId.isNotEmpty
          ? '${parentId}_$pathIndex'
          : 'path_${pathIndex}_${d.hashCode}';
    }
    if (!seenIds.add(id)) {
      final baseId = id;
      int suffix = 1;
      do {
        id = '${baseId}_$suffix';
        suffix++;
      } while (!seenIds.add(id));
    }
    pathIndex++;

    final classAttr = element.getAttribute('class') ?? '';
    final mergedCss = <String, String>{};
    for (final cls in classAttr.split(_whitespaceRegex)) {
      if (cls.isNotEmpty && classProps.containsKey(cls)) {
        mergedCss.addAll(classProps[cls]!);
      }
    }

    // Inline style attribute overrides CSS classes if present.
    final inlineStyle = element.getAttribute('style') ?? '';
    for (final decl in _cssDeclRegex.allMatches(inlineStyle)) {
      final key = decl.group(1)?.trim().toLowerCase();
      final val = decl.group(2)?.trim();
      if (key != null && val != null && val.isNotEmpty) {
        mergedCss[key] = val;
      }
    }

    final fillStr = (element.getAttribute('fill') ?? mergedCss['fill'] ?? '').trim();
    final strokeStr =
        (element.getAttribute('stroke') ?? mergedCss['stroke'] ?? '').trim();
    final strokeWidthRaw =
        element.getAttribute('stroke-width') ?? mergedCss['stroke-width'];
    double strokeWidth = _parseStrokeWidth(strokeWidthRaw);
    if (strokeWidth == 0.0 &&
        strokeStr.isNotEmpty &&
        strokeStr.toLowerCase() != 'none') {
      strokeWidth = 1.5;
    }

    final lowerFill = fillStr.toLowerCase();
    final bool hasStroke =
        strokeStr.isNotEmpty && strokeStr.toLowerCase() != 'none';
    final bool isOutline = lowerFill.isEmpty ||
        lowerFill == '#000' ||
        lowerFill == '#000000' ||
        lowerFill == 'black' ||
        (lowerFill == 'none' && !hasStroke);

    final int? strokeColorVal =
        hasStroke ? _parseSvgColorValue(strokeStr, fallback: 0xFF000000) : null;

    shapes.add(
      RawSvgShape(
        id: id,
        pathData: d,
        isOutline: isOutline,
        baseColorValue: isOutline ? 0xFF000000 : _parseSvgColorValue(fillStr),
        strokeColorValue: strokeColorVal,
        strokeWidth: strokeWidth,
      ),
    );
  }

  return shapes;
}

/// Isolate-safe JSON decoder.
Map<String, dynamic> decodeJsonIsolate(String jsonStr) {
  final decoded = jsonDecode(jsonStr);
  if (decoded is! Map) {
    throw const FormatException('Expected top-level JSON object.');
  }
  return Map<String, dynamic>.from(decoded);
}

/// Isolate-safe JSON encoder.
String encodeJsonIsolate(Map<String, dynamic> data) => jsonEncode(data);
