import 'dart:ui' as ui;

import 'package:coloring_book_app/features/coloring/presentation/canvas/models/svg_shape.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/painters/stroke_painter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

/// Paints a shape's stroke layer using the 4-tier GPU caching pipeline:
/// Layer 0: flattened earlier-session PNG (`baseLayer`)
/// Layer 1: per-shape GPU `ui.Image` cropped to `shapeRect`
/// Layer 2: recent `ui.Picture` delta
/// Layer 3: live active stroke (<= 150 points)
///
/// Uses a bounded `saveLayer` when [useSaveLayer] is true so `BlendMode.clear`
/// eraser strokes erase painted strokes and reveal the underlying fill color.
class CachedStrokePainter extends CustomPainter {
  final ValueGetter<ui.Image?> baseLayerGetter;
  final ValueGetter<double> baseLayerScaleGetter;
  final ValueGetter<bool> isBaseVisibleGetter;
  final Rect? shapeRect;
  final Map<String, ui.Picture?> cachedPictures;
  final Map<String, ui.Image?> cachedImages;
  final Map<String, double> cachedImageScales;
  final Path? clipPath;
  final String shapeId;
  final ValueGetter<String?> activeShapeIdGetter;
  final ValueGetter<Stroke?> activeStrokeGetter;
  final Offset imageOrigin;
  final bool useSaveLayer;

  CachedStrokePainter({
    required this.cachedPictures,
    required this.cachedImages,
    required this.shapeId,
    required this.activeShapeIdGetter,
    required this.activeStrokeGetter,
    this.imageOrigin = Offset.zero,
    this.cachedImageScales = const <String, double>{},
    this.clipPath,
    this.shapeRect,
    this.useSaveLayer = true,
    ValueGetter<ui.Image?>? baseLayerGetter,
    ValueGetter<double>? baseLayerScaleGetter,
    ValueGetter<bool>? isBaseVisibleGetter,
    super.repaint,
  })  : baseLayerGetter = baseLayerGetter ?? _noBaseLayer,
        baseLayerScaleGetter = baseLayerScaleGetter ?? _unitScale,
        isBaseVisibleGetter = isBaseVisibleGetter ?? _hidden;

  static ui.Image? _noBaseLayer() => null;
  static double _unitScale() => 1.0;
  static bool _hidden() => false;

  static final Paint _basePaint = Paint()..filterQuality = FilterQuality.medium;
  static final Paint imagePaint = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _identityImagePaint = Paint();
  static final Paint _layerPaint = Paint();

  void _paintBaseLayer(Canvas canvas) {
    final base = baseLayerGetter();
    final rect = shapeRect;
    if (base == null || rect == null || !isBaseVisibleGetter()) return;
    final k = baseLayerScaleGetter();
    final imageBounds =
        Rect.fromLTWH(0, 0, base.width.toDouble(), base.height.toDouble());
    final src = Rect.fromLTRB(
      rect.left * k,
      rect.top * k,
      rect.right * k,
      rect.bottom * k,
    ).intersect(imageBounds);
    if (src.isEmpty) return;
    final dst = Rect.fromLTRB(
      src.left / k,
      src.top / k,
      src.right / k,
      src.bottom / k,
    );
    canvas.drawImageRect(base, src, dst, _basePaint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final base = baseLayerGetter();
    final bool hasBase = base != null && isBaseVisibleGetter();
    final img = cachedImages[shapeId];
    final pic = cachedPictures[shapeId];
    final Stroke? live =
        activeShapeIdGetter() == shapeId ? activeStrokeGetter() : null;

    if (!hasBase && img == null && pic == null && live == null) return;

    final clip = clipPath;
    if (clip != null) {
      canvas
        ..save()
        ..clipPath(clip);
    }

    if (useSaveLayer) {
      canvas.saveLayer(shapeRect, _layerPaint);
    }

    if (hasBase) _paintBaseLayer(canvas);

    if (img != null) {
      final k = cachedImageScales[shapeId] ?? 1.0;
      if (k == 1.0) {
        canvas.drawImage(img, imageOrigin, _identityImagePaint);
      } else {
        canvas.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          Rect.fromLTWH(
            imageOrigin.dx,
            imageOrigin.dy,
            img.width / k,
            img.height / k,
          ),
          imagePaint,
        );
      }
    }

    if (pic != null) canvas.drawPicture(pic);

    if (live != null) {
      StrokePainter(selectedTool: '', strokes: [live]).paint(canvas, size);
    }

    if (useSaveLayer) {
      canvas.restore();
    }
    if (clip != null) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CachedStrokePainter oldDelegate) => false;
}

/// Paints a shape's fill color and optional SVG line-art stroke outline.
class FillPainter extends CustomPainter {
  final Path path;
  final Color? fillColor;
  final ValueGetter<Color>? fillColorGetter;
  final Color? strokeColor;
  final double strokeWidth;

  FillPainter({
    required this.path,
    this.fillColor,
    this.fillColorGetter,
    this.strokeColor,
    this.strokeWidth = 0.0,
    super.repaint,
  }) : assert(fillColor != null || fillColorGetter != null);

  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _outlinePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  Color get _color => fillColorGetter?.call() ?? fillColor!;

  @override
  void paint(Canvas canvas, Size size) {
    _fillPaint.color = _color;
    canvas.drawPath(path, _fillPaint);

    if (strokeColor != null && strokeWidth > 0) {
      _outlinePaint
        ..color = strokeColor!
        ..strokeWidth = strokeWidth;
      canvas.drawPath(path, _outlinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant FillPainter oldDelegate) =>
      fillColorGetter != null ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Paints crisp line-art strokes on top of all regions so brush strokes inside
/// a region never cover the black SVG outline borders.
class OutlineOverlayPainter extends CustomPainter {
  final List<SvgShape> shapes;

  OutlineOverlayPainter({required this.shapes});

  static final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    for (final shape in shapes) {
      if (shape.strokeColor != null && shape.strokeWidth > 0) {
        _strokePaint
          ..color = shape.strokeColor!
          ..strokeWidth = shape.strokeWidth;
        canvas.drawPath(shape.parsedPath, _strokePaint);
      } else if (shape.isOutline) {
        _fillPaint.color = shape.baseColor;
        canvas.drawPath(shape.parsedPath, _fillPaint);
      }
    }
  }

  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(covariant OutlineOverlayPainter oldDelegate) =>
      oldDelegate.shapes != shapes;
}

/// Subtle light tint overlay highlighting the active drawing shape.
class SelectionHighlightPainter extends CustomPainter {
  final ValueGetter<Path?> selectedPathGetter;

  SelectionHighlightPainter({
    required this.selectedPathGetter,
    super.repaint,
  });

  static final Paint _tint = Paint()
    ..style = PaintingStyle.fill
    ..color = Colors.blue.withValues(alpha: 0.05);

  @override
  void paint(Canvas canvas, Size size) {
    final path = selectedPathGetter();
    if (path != null) canvas.drawPath(path, _tint);
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(covariant SelectionHighlightPainter oldDelegate) => false;
}

/// Accepts pointer hit-tests only inside [path] without clipping its child.
class PathHitRegion extends SingleChildRenderObjectWidget {
  const PathHitRegion({super.key, required this.path, super.child});

  final Path path;

  @override
  RenderPathHitRegion createRenderObject(BuildContext context) =>
      RenderPathHitRegion(path);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPathHitRegion renderObject,
  ) =>
      renderObject.path = path;
}

class RenderPathHitRegion extends RenderProxyBox {
  RenderPathHitRegion(this.path);

  Path path;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!path.contains(position)) return false;
    return super.hitTest(result, position: position);
  }
}

/// Clips a child widget to an SVG region's [parsedPath].
class ElementPathClipper extends CustomClipper<Path> {
  final Path parsedPath;

  ElementPathClipper({required this.parsedPath});

  @override
  Path getClip(Size size) => parsedPath;

  @override
  bool shouldReclip(covariant ElementPathClipper oldClipper) =>
      oldClipper.parsedPath != parsedPath;
}
