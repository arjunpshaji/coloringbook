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
    final paint = Paint()
      ..blendMode = BlendMode.clear
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    if (stroke.points.length == 1) {
      canvas.drawCircle(
        stroke.points.first,
        stroke.width / 2,
        Paint()..blendMode = BlendMode.clear,
      );
      return;
    }

    _drawPath(canvas, stroke.points, paint);
  }

  void _drawMarker(Canvas canvas, Stroke stroke) {
    final inner = Paint()
      ..color = stroke.color.withValues(alpha: 0.4)
      ..strokeWidth = stroke.width + 2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)
      ..style = PaintingStyle.stroke;

    _drawPath(canvas, stroke.points, inner);

    final center = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.bevel
      ..isAntiAlias = true;

    _drawPath(canvas, stroke.points, center);
  }

  void _drawBrushEdge(Canvas canvas, Stroke stroke) {
    if (stroke.points.length < 2) return;

    final smoothPath = _buildSmoothPath(stroke.points);
    final w = stroke.width;

    const layers = [
      (0.05, 1.55, 0.68),
      (0.14, 1.32, 0.42),
      (0.30, 1.12, 0.26),
      (0.52, 0.90, 0.16),
      (0.82, 0.68, 0.15),
    ];

    for (final (alpha, wMul, bMul) in layers) {
      canvas.drawPath(
        smoothPath,
        Paint()
          ..color = stroke.color.withValues(alpha: alpha)
          ..strokeWidth = w * wMul
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * bMul),
      );
    }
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
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    _drawPath(canvas, stroke.points, paint);
  }

  void _drawGlitter(Canvas canvas, Stroke stroke) {
    final basePaint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    _drawPath(canvas, stroke.points, basePaint);

    final rand = Random(stroke.hashCode ^ 8888);

    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)
      ..isAntiAlias = true;

    final corePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..isAntiAlias = true;

    final starPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    for (int i = 1; i < stroke.points.length; i++) {
      final a = stroke.points[i - 1];
      final b = stroke.points[i];
      var dir = b - a;
      final len = dir.distance;
      if (len == 0) continue;
      dir = dir / len;
      final n = Offset(-dir.dy, dir.dx);
      final steps = max(1, (len / 8).floor());

      for (int s = 0; s < steps; s++) {
        final t = s / steps;
        final base = Offset(
          ui.lerpDouble(a.dx, b.dx, t)!,
          ui.lerpDouble(a.dy, b.dy, t)!,
        );
        final spread = (rand.nextDouble() - 0.5) * stroke.width * 2;
        final along = (rand.nextDouble() - 0.5) * stroke.width * 1.2;
        final p = base + n * spread + dir * along;

        canvas.drawCircle(p, 1.5 + rand.nextDouble() * 1.5, glowPaint);
        canvas.drawCircle(p, 0.6 + rand.nextDouble() * 0.4, corePaint);

        if (rand.nextDouble() < 0.1) {
          _drawStarOptimized(
            canvas,
            p,
            1.2 + rand.nextDouble() * 0.8,
            starPaint,
          );
        }
      }
    }
  }

  static final Paint _crossPaint = Paint()
    ..strokeWidth = 0.8
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;

  void _drawStarOptimized(
    Canvas canvas,
    Offset center,
    double size,
    Paint paint,
  ) {
    canvas.drawLine(center + Offset(-size, 0), center + Offset(size, 0), paint);
    canvas.drawLine(center + Offset(0, -size), center + Offset(0, size), paint);

    _crossPaint.color = paint.color.withValues(alpha: 0.5);
    final s45 = size * 0.7;
    canvas.drawLine(
      center + Offset(-s45, -s45),
      center + Offset(s45, s45),
      _crossPaint,
    );
    canvas.drawLine(
      center + Offset(s45, -s45),
      center + Offset(-s45, s45),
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
    final paint = Paint()
      ..color = stroke.color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final samples = _resampleByDistance(stroke.points, stroke.width * 2.2);
    for (final p in samples) {
      _drawStarShape(canvas, p, stroke.width * 1.2, paint);
    }
  }

  void _drawStarShape(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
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
    canvas.drawPath(path, paint);
  }

  void _drawPattern2(Canvas canvas, Stroke stroke) {
    final paint = Paint()..color = stroke.color;
    final samples = _resampleByDistance(stroke.points, stroke.width * 2.8);

    for (final p in samples) {
      canvas.drawCircle(p, stroke.width * 0.3, paint);
      canvas.drawCircle(p + Offset(stroke.width, 0), stroke.width * 0.3, paint);
      canvas.drawCircle(p + Offset(-stroke.width, 0), stroke.width * 0.3, paint);
      canvas.drawCircle(p + Offset(0, stroke.width), stroke.width * 0.3, paint);
      canvas.drawCircle(p + Offset(0, -stroke.width), stroke.width * 0.3, paint);
      canvas.drawCircle(p, stroke.width * 0.6, paint);
    }
  }

  void _drawPattern3(Canvas canvas, Stroke stroke) {
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width * 0.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (stroke.points.length == 1) {
      canvas.drawCircle(stroke.points.first, stroke.width * 0.4, paint);
      return;
    }

    for (int i = 0; i < stroke.points.length - 1; i++) {
      final p1 = stroke.points[i];
      final p2 = stroke.points[i + 1];
      final offset = i.isEven ? 5.0 : -5.0;
      final zigZagPoint = Offset(
        (p1.dx + p2.dx) / 2,
        (p1.dy + p2.dy) / 2 + offset,
      );
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(zigZagPoint.dx, zigZagPoint.dy);
      canvas.drawPath(path, paint);
    }
  }

  void _drawPattern4(Canvas canvas, Stroke stroke) {
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width * 0.7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (stroke.points.length == 1) {
      canvas.drawPoints(ui.PointMode.points, [stroke.points.first], paint);
      return;
    }

    for (int i = 0; i < stroke.points.length - 1; i++) {
      final p = stroke.points[i];
      final dy = sin(i * 0.5) * (stroke.width * 1.5);
      canvas.drawPoints(ui.PointMode.points, [Offset(p.dx, p.dy + dy)], paint);
    }
  }

  void _drawPattern5(Canvas canvas, Stroke stroke) {
    final paint = Paint()
      ..color = stroke.color.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    final samples = _resampleByDistance(stroke.points, stroke.width * 0.9);
    for (int i = 0; i < samples.length; i++) {
      final p = samples[i];
      canvas.drawCircle(p, stroke.width * 0.6, paint);
      if (i % 3 == 0) {
        final r1 = ((i * 1664525 + 1013904223) & 0xFFFF) / 0xFFFF * 4.0;
        final r2 = ((i * 22695477 + 1) & 0xFFFF) / 0xFFFF * 4.0;
        canvas.drawCircle(p + Offset(r1, r2), stroke.width * 0.25, paint);
      }
    }
  }

  void _drawPattern6(Canvas canvas, Stroke stroke) {
    final paint = Paint()
      ..color = stroke.color.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    final samples = _resampleByDistance(stroke.points, stroke.width * 2.4);
    for (final p in samples) {
      for (int k = 0; k < 4; k++) {
        final angle = (k * 90) * pi / 180;
        final petalOffset = Offset(
          p.dx + cos(angle) * stroke.width,
          p.dy + sin(angle) * stroke.width,
        );
        canvas.drawCircle(petalOffset, stroke.width * 0.5, paint);
      }
      canvas.drawCircle(p, stroke.width * 0.4, paint);
    }
  }

  void _drawPattern7(Canvas canvas, Stroke stroke) {
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width * 0.5
      ..style = PaintingStyle.stroke;

    for (final p in stroke.points) {
      canvas.drawLine(
        Offset(p.dx - stroke.width, p.dy - stroke.width),
        Offset(p.dx + stroke.width, p.dy + stroke.width),
        paint,
      );
    }
  }

  void _drawPattern8(Canvas canvas, Stroke stroke) {
    final paint1 = Paint()
      ..color = stroke.color.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;
    final paint2 = Paint()
      ..color = stroke.color.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    for (final p in stroke.points) {
      canvas.drawCircle(p, stroke.width, paint1);
      canvas.drawCircle(p, stroke.width * 0.6, paint2);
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
