import 'dart:math';
import 'dart:ui' as ui;

import 'package:coloring_book_app/features/coloring/presentation/canvas/models/svg_shape.dart';
import 'package:material_ui/material_ui.dart';

/// Paints vector strokes using the exact tool algorithm (pencil, soft smudge
/// brush, chisel marker, glitter, distance-resampled patterns 1-8, and
/// BlendMode.clear eraser).
class StrokePainter extends CustomPainter {
  final String selectedTool;
  final List<Stroke> strokes;
  final int _totalPoints;

  StrokePainter({required this.selectedTool, required this.strokes})
      : _totalPoints = strokes.fold(0, (sum, s) => sum + s.points.length);

  // Reusable Paint & MaskFilter caches (UI-thread synchronous only).
  static final Paint _reusableStrokePaint = Paint()..isAntiAlias = true;
  static final Paint _reusableFillPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  static final Paint _markerBlurPaint = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;
  static final Paint _glitterGlowPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.4)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)
    ..isAntiAlias = true;
  static final Paint _glitterCorePaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.9)
    ..isAntiAlias = true;
  static final Paint _glitterStarPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.8)
    ..strokeWidth = 0.8
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  static final Paint _crossPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.4)
    ..strokeWidth = 0.8
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;

  static const _brushLayers = [
    (0.05, 1.55, 0.68),
    (0.14, 1.32, 0.42),
    (0.30, 1.12, 0.26),
    (0.52, 0.90, 0.16),
    (0.82, 0.68, 0.15),
  ];
  static final Map<double, List<MaskFilter>> _brushFilterCache = {};

  static List<MaskFilter> _filtersForWidth(double width) {
    final existing = _brushFilterCache[width];
    if (existing != null) return existing;
    if (_brushFilterCache.length >= 32) {
      _brushFilterCache.remove(_brushFilterCache.keys.first);
    }
    final created = [
      for (final (_, _, bMul) in _brushLayers)
        MaskFilter.blur(BlurStyle.normal, width * bMul),
    ];
    _brushFilterCache[width] = created;
    return created;
  }

  @override
  bool shouldRepaint(covariant StrokePainter oldDelegate) {
    return oldDelegate._totalPoints != _totalPoints ||
        oldDelegate.strokes.length != strokes.length ||
        oldDelegate.selectedTool != selectedTool;
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;

      switch (stroke.toolType) {
        case 'eraser':
          _drawEraser(canvas, stroke);
          break;
        case 'marker':
          _drawMarker(canvas, stroke);
          break;
        case 'brush':
          _drawBrushEdge(canvas, stroke);
          break;
        case 'glitter':
          _drawGlitter(canvas, stroke);
          break;
        case 'pattern_1':
          _drawPattern1(canvas, stroke);
          break;
        case 'pattern_2':
          _drawPattern2(canvas, stroke);
          break;
        case 'pattern_3':
          _drawPattern3(canvas, stroke);
          break;
        case 'pattern_4':
          _drawPattern4(canvas, stroke);
          break;
        case 'pattern_5':
          _drawPattern5(canvas, stroke);
          break;
        case 'pattern_6':
          _drawPattern6(canvas, stroke);
          break;
        case 'pattern_7':
          _drawPattern7(canvas, stroke);
          break;
        case 'pattern_8':
          _drawPattern8(canvas, stroke);
          break;
        default:
          _drawNormal(canvas, stroke);
      }
    }
  }

  void _drawEraser(Canvas canvas, Stroke stroke) {
    if (stroke.points.length == 1) {
      _reusableFillPaint
        ..blendMode = BlendMode.clear
        ..color = Colors.transparent;
      canvas.drawCircle(
        stroke.points.first,
        stroke.width / 2,
        _reusableFillPaint,
      );
      _reusableFillPaint.blendMode = BlendMode.srcOver;
      return;
    }

    _reusableStrokePaint
      ..blendMode = BlendMode.clear
      ..color = Colors.transparent
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = null;

    _drawPath(canvas, stroke.points, _reusableStrokePaint);
    _reusableStrokePaint.blendMode = BlendMode.srcOver;
  }

  void _drawMarker(Canvas canvas, Stroke stroke) {
    _markerBlurPaint
      ..color = stroke.color.withValues(alpha: 0.4)
      ..strokeWidth = stroke.width + 2;
    _drawPath(canvas, stroke.points, _markerBlurPaint);

    _reusableStrokePaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.bevel
      ..maskFilter = null;
    _drawPath(canvas, stroke.points, _reusableStrokePaint);
  }

  void _drawBrushEdge(Canvas canvas, Stroke stroke) {
    if (stroke.points.length < 2) return;

    final smoothPath = _buildSmoothPath(stroke.points);
    final w = stroke.width;
    final filters = _filtersForWidth(w);

    final paint = _reusableStrokePaint
      ..blendMode = BlendMode.srcOver
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (int i = 0; i < _brushLayers.length; i++) {
      final (alpha, wMul, _) = _brushLayers[i];
      paint
        ..color = stroke.color.withValues(alpha: alpha)
        ..strokeWidth = w * wMul
        ..maskFilter = filters[i];
      canvas.drawPath(smoothPath, paint);
    }
    paint.maskFilter = null;
  }

  Path _buildSmoothPath(List<Offset> points) {
    final path = Path();
    if (points.length < 2) return path;
    path.moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      if (i == 0) {
        path.lineTo(mid.dx, mid.dy);
      } else {
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
    }
    path.lineTo(points.last.dx, points.last.dy);
    return path;
  }

  void _drawNormal(Canvas canvas, Stroke stroke) {
    _reusableStrokePaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = null;

    _drawPath(canvas, stroke.points, _reusableStrokePaint);
  }

  void _drawGlitter(Canvas canvas, Stroke stroke) {
    _reusableStrokePaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = null;

    _drawPath(canvas, stroke.points, _reusableStrokePaint);

    final rand = Random(stroke.hashCode ^ 8888);

    for (int i = 1; i < stroke.points.length; i++) {
      final a = stroke.points[i - 1];
      final b = stroke.points[i];
      final dx = b.dx - a.dx;
      final dy = b.dy - a.dy;
      final len = sqrt(dx * dx + dy * dy);
      if (len == 0) continue;
      final dirX = dx / len;
      final dirY = dy / len;
      final normX = -dirY;
      final normY = dirX;
      final steps = max(1, (len / 8).floor());

      for (int s = 0; s < steps; s++) {
        final t = s / steps;
        final baseX = a.dx + dx * t;
        final baseY = a.dy + dy * t;
        final spread = (rand.nextDouble() - 0.5) * stroke.width * 2;
        final along = (rand.nextDouble() - 0.5) * stroke.width * 1.2;
        final p = Offset(
          baseX + normX * spread + dirX * along,
          baseY + normY * spread + dirY * along,
        );

        canvas.drawCircle(p, 1.5 + rand.nextDouble() * 1.5, _glitterGlowPaint);
        canvas.drawCircle(p, 0.6 + rand.nextDouble() * 0.4, _glitterCorePaint);

        if (rand.nextDouble() < 0.1) {
          _drawStarOptimized(canvas, p, 1.2 + rand.nextDouble() * 0.8);
        }
      }
    }
  }

  void _drawStarOptimized(Canvas canvas, Offset center, double size) {
    canvas.drawLine(
      Offset(center.dx - size, center.dy),
      Offset(center.dx + size, center.dy),
      _glitterStarPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - size),
      Offset(center.dx, center.dy + size),
      _glitterStarPaint,
    );

    final s45 = size * 0.7;
    canvas.drawLine(
      Offset(center.dx - s45, center.dy - s45),
      Offset(center.dx + s45, center.dy + s45),
      _crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx + s45, center.dy - s45),
      Offset(center.dx - s45, center.dy + s45),
      _crossPaint,
    );
  }

  /// Resamples points along stroke arc length so pattern stamp density stays
  /// uniform regardless of finger swipe speed.
  List<Offset> _resampleByDistance(List<Offset> points, double spacing) {
    if (points.isEmpty) return const [];
    final safeSpacing = max(2.0, spacing);
    final result = <Offset>[points.first];
    double accumulated = 0.0;
    Offset prev = points.first;

    for (int i = 1; i < points.length; i++) {
      final curr = points[i];
      var segment = curr - prev;
      var dist = segment.distance;
      if (dist <= 0) continue;

      while (accumulated + dist >= safeSpacing) {
        final needed = safeSpacing - accumulated;
        final t = needed / dist;
        final sample = Offset(
          prev.dx + segment.dx * t,
          prev.dy + segment.dy * t,
        );
        result.add(sample);
        prev = sample;
        segment = curr - prev;
        dist = segment.distance;
        accumulated = 0.0;
      }
      accumulated += dist;
      prev = curr;
    }

    return result;
  }

  void _drawPattern1(Canvas canvas, Stroke stroke) {
    _reusableFillPaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color;

    final samples = _resampleByDistance(stroke.points, stroke.width * 2.2);
    final combinedPath = Path();
    final starSize = stroke.width * 1.2;
    for (final p in samples) {
      _appendStarShape(combinedPath, p, starSize);
    }
    canvas.drawPath(combinedPath, _reusableFillPaint);
  }

  void _appendStarShape(Path path, Offset center, double size) {
    const int points = 5;
    final double outerRadius = size;
    final double innerRadius = size * 0.45;
    double angle = -pi / 2;

    for (int i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      angle += pi / points;
    }
    path.close();
  }

  void _drawPattern2(Canvas canvas, Stroke stroke) {
    _reusableFillPaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color;
    final samples = _resampleByDistance(stroke.points, stroke.width * 2.8);
    final petalR = stroke.width * 0.3;
    final centerR = stroke.width * 0.6;
    final w = stroke.width;

    for (final p in samples) {
      canvas.drawCircle(p, petalR, _reusableFillPaint);
      canvas.drawCircle(Offset(p.dx + w, p.dy), petalR, _reusableFillPaint);
      canvas.drawCircle(Offset(p.dx - w, p.dy), petalR, _reusableFillPaint);
      canvas.drawCircle(Offset(p.dx, p.dy + w), petalR, _reusableFillPaint);
      canvas.drawCircle(Offset(p.dx, p.dy - w), petalR, _reusableFillPaint);
      canvas.drawCircle(p, centerR, _reusableFillPaint);
    }
  }

  void _drawPattern3(Canvas canvas, Stroke stroke) {
    _reusableStrokePaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color
      ..strokeWidth = stroke.width * 0.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.miter
      ..maskFilter = null;

    if (stroke.points.length == 1) {
      canvas.drawCircle(
        stroke.points.first,
        stroke.width * 0.4,
        _reusableStrokePaint,
      );
      return;
    }

    final path = Path();
    for (int i = 0; i < stroke.points.length - 1; i++) {
      final p1 = stroke.points[i];
      final p2 = stroke.points[i + 1];
      final offset = i.isEven ? 5.0 : -5.0;
      path.moveTo(p1.dx, p1.dy);
      path.lineTo((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2 + offset);
    }
    canvas.drawPath(path, _reusableStrokePaint);
  }

  void _drawPattern4(Canvas canvas, Stroke stroke) {
    _reusableStrokePaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color
      ..strokeWidth = stroke.width * 0.7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = null;

    if (stroke.points.length == 1) {
      canvas.drawPoints(
        ui.PointMode.points,
        stroke.points,
        _reusableStrokePaint,
      );
      return;
    }

    final amp = stroke.width * 1.5;
    final pts = <Offset>[
      for (int i = 0; i < stroke.points.length - 1; i++)
        Offset(stroke.points[i].dx, stroke.points[i].dy + sin(i * 0.5) * amp),
    ];
    canvas.drawPoints(ui.PointMode.points, pts, _reusableStrokePaint);
  }

  void _drawPattern5(Canvas canvas, Stroke stroke) {
    _reusableFillPaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color.withValues(alpha: 0.9);

    final samples = _resampleByDistance(stroke.points, stroke.width * 0.9);
    final rMain = stroke.width * 0.6;
    final rDot = stroke.width * 0.25;
    for (int i = 0; i < samples.length; i++) {
      final p = samples[i];
      canvas.drawCircle(p, rMain, _reusableFillPaint);
      if (i % 3 == 0) {
        final r1 = ((i * 1664525 + 1013904223) & 0xFFFF) / 0xFFFF * 4.0;
        final r2 = ((i * 22695477 + 1) & 0xFFFF) / 0xFFFF * 4.0;
        canvas.drawCircle(Offset(p.dx + r1, p.dy + r2), rDot, _reusableFillPaint);
      }
    }
  }

  void _drawPattern6(Canvas canvas, Stroke stroke) {
    _reusableFillPaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color.withValues(alpha: 0.9);

    final samples = _resampleByDistance(stroke.points, stroke.width * 2.4);
    final w = stroke.width;
    final petalR = w * 0.5;
    final centerR = w * 0.4;
    for (final p in samples) {
      canvas.drawCircle(Offset(p.dx + w, p.dy), petalR, _reusableFillPaint);
      canvas.drawCircle(Offset(p.dx, p.dy + w), petalR, _reusableFillPaint);
      canvas.drawCircle(Offset(p.dx - w, p.dy), petalR, _reusableFillPaint);
      canvas.drawCircle(Offset(p.dx, p.dy - w), petalR, _reusableFillPaint);
      canvas.drawCircle(p, centerR, _reusableFillPaint);
    }
  }

  void _drawPattern7(Canvas canvas, Stroke stroke) {
    _reusableStrokePaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color
      ..strokeWidth = stroke.width * 0.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt
      ..maskFilter = null;

    final w = stroke.width;
    for (final p in stroke.points) {
      canvas.drawLine(
        Offset(p.dx - w, p.dy - w),
        Offset(p.dx + w, p.dy + w),
        _reusableStrokePaint,
      );
    }
  }

  void _drawPattern8(Canvas canvas, Stroke stroke) {
    final w = stroke.width;
    final innerR = w * 0.6;
    _reusableFillPaint
      ..blendMode = BlendMode.srcOver
      ..color = stroke.color.withValues(alpha: 0.4);
    for (final p in stroke.points) {
      canvas.drawCircle(p, w, _reusableFillPaint);
    }
    _reusableFillPaint.color = stroke.color.withValues(alpha: 0.9);
    for (final p in stroke.points) {
      canvas.drawCircle(p, innerR, _reusableFillPaint);
    }
  }

  void _drawPath(Canvas canvas, List<Offset> points, Paint paint) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }
}
