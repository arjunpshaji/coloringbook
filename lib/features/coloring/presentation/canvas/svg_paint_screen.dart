import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/core/config/network_guard.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/models/svg_shape.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/painters/canvas_painters.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/painters/stroke_painter.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/widgets/brush_size_dialog.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/widgets/drawing_tools_and_palette_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/preview/colored_image_preview_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:path_drawing/path_drawing.dart';
import 'package:responsive_builder/responsive_builder.dart';
import 'package:screenshot/screenshot.dart';

/// Interactive SVG vector-region coloring canvas with 4-tier GPU caching,
/// undo/redo command history, adaptive landscape rails, and local-first save.
///
/// Per-pointer drawing stays on dedicated [ValueNotifier] channels for 60 fps
/// performance while repositories and studio preferences come from Riverpod.
class SvgPaintScreen extends ConsumerStatefulWidget {
  final ColoringTemplate template;
  final SavedArtwork? existingArtwork;
  final ArtworkStorageRepository? storageRepository;
  final GalleryExportService? exportService;
  final ShareService? shareService;

  @visibleForTesting
  static Future<String> Function(String url)? debugSvgFetcher;

  const SvgPaintScreen({
    super.key,
    required this.template,
    this.existingArtwork,
    this.storageRepository,
    this.exportService,
    this.shareService,
  });

  @override
  ConsumerState<SvgPaintScreen> createState() => _SvgPaintScreenState();
}

class _SvgPaintScreenState extends ConsumerState<SvgPaintScreen> {
  ArtworkStorageRepository get _storage =>
      widget.storageRepository ?? ref.read(storageRepositoryProvider);
  GalleryExportService? get _exportOverride => widget.exportService;
  ShareService? get _shareOverride => widget.shareService;
  late final TransformationController _transformationController;
  final GlobalKey _viewportKey = GlobalKey();

  List<SvgShape> _shapes = [];
  Rect _combinedBounds = Rect.zero;
  SvgShape? _selectedShape;
  bool _loadingImage = true;
  bool _loadFailed = false;
  bool _isSavingArtwork = false;
  bool _hasBeenReset = false;
  bool _hasVisibleContent = false;
  int _contentCheckSeq = 0;

  SavedArtwork? _activeSavedArtwork;

  final Map<String, List<Stroke>> _strokesByShape = {};
  final Map<String, ValueNotifier<int>> _strokeNotifiers = {};
  final Map<String, ValueNotifier<int>> _fillNotifiers = {};
  final ValueNotifier<int> _selectionVersion = ValueNotifier(0);
  final ValueNotifier<int> _headerVersion = ValueNotifier(0);
  final ValueNotifier<int> _totalActivePointers = ValueNotifier(0);

  Uint8List? _blankCanvasRgba;
  int _blankCanvasWidth = 0;
  int _blankCanvasHeight = 0;

  void _refreshHeader() => _headerVersion.value++;

  Timer? _contentRefreshTimer;
  static const Duration _kContentRefreshDelay = Duration(milliseconds: 600);

  final Map<String, Color> _fillColors = {};
  final Map<String, Color> _baseColors = {};
  final Map<String, Color> _initialSavedFills = {};

  Color _brushColor = const Color(0xFF2D6373);
  double _brushWidth = 16.0;
  String _selectedTool = 'bucket_fill';
  bool _panMode = false;

  final List<CanvasAction> _undoStack = [];
  final List<CanvasAction> _redoStack = [];

  // 4-Tier GPU Caching State
  final Map<String, ui.Picture?> _cachedPictures = {};
  final Map<String, ui.Image?> _cachedImages = {};
  final Map<String, int> _splitCounts = {};
  final Map<String, int> _bakedStrokeCount = {};
  final Map<String, Rect> _rasterRects = {};
  final Map<String, int> _commitCounts = {};
  final Map<String, double> _cachedImageScales = {};
  final Set<String> _rasterizing = {};

  double _bakeScale = 2.0;
  static const double _kMaxBakePixels = 4000000;
  static const double _kStrokeLayerMaxSide = 2048;
  static const int _kFlattenEveryCommits = 5;
  static const int _kRasterizeEveryCommits = 5;
  static const int _kAutoSplitThreshold = 150;
  static final double _kMaxZoom = AppConfig.canvasMaxZoom;
  static final int _kUndoLimit = AppConfig.undoHistoryLimit;

  ui.Image? _baseStrokeLayer;
  double _baseLayerScale = 1.0;
  final Set<String> _baseHiddenShapes = {};
  int _resetGeneration = 0;

  int _activePointers = 0;
  final List<SvgShape> _pendingFillShapes = [];
  int? _pendingFillPointer;
  Offset? _pendingFillOrigin;

  Stroke? _currentActiveStroke;
  String? _currentActiveShapeId;

  Timer? _repaintTimer;
  DateTime? _lastRepaint;

  static final CacheManager _svgCache = CacheManager(
    Config(
      'coloringSvgCache',
      stalePeriod: Duration(days: AppConfig.svgCacheStaleDays),
      maxNrOfCacheObjects: AppConfig.svgCacheMaxObjects,
    ),
  );

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _transformationController = TransformationController();
    _activeSavedArtwork = widget.existingArtwork;

    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeCanvas());
  }

  Future<void> _initializeCanvas() async {
    if (mounted && (_loadFailed || !_loadingImage)) {
      setState(() {
        _loadingImage = true;
        _loadFailed = false;
      });
    }
    final loaded = await _loadSvgShapes();
    if (loaded && _activeSavedArtwork != null && mounted) {
      await _loadSavedDrawing(_activeSavedArtwork!);
    }
    if (mounted) {
      setState(() {
        _loadingImage = false;
        _loadFailed = !loaded;
      });
    }
  }

  Future<String?> _fetchSvgSource() async {
    final source = widget.template.svgSource;
    final fetcher = SvgPaintScreen.debugSvgFetcher;
    if (fetcher != null) return fetcher(source);

    if (widget.template.isAssetSvg) {
      return rootBundle.loadString(source);
    }

    final validUri = AppConfig.validateRemoteSvgUri(source);
    if (validUri == null) {
      debugPrint('Blocked disallowed remote SVG URL: $source');
      return null;
    }

    final timeout = Duration(seconds: AppConfig.networkTimeoutSeconds);
    final maxBytes = AppConfig.maxSvgBytes;
    final urlString = validUri.toString();

    if (!kIsWeb) {
      try {
        final cached = await _svgCache.getFileFromCache(urlString);
        if (cached != null &&
            cached.validTill.isAfter(DateTime.now()) &&
            await cached.file.exists()) {
          final fileSize = await cached.file.length();
          if (fileSize <= maxBytes) {
            return await cached.file.readAsString();
          }
          await _svgCache.removeFile(urlString);
        }
      } catch (e) {
        debugPrint('SVG cache lookup failed, fetching via network: $e');
      }
    }

    final deadline = DateTime.now().add(timeout);
    final dnsTimeout = deadline.difference(DateTime.now());
    if (dnsTimeout <= Duration.zero) {
      throw TimeoutException('Remote SVG request timed out', timeout);
    }
    final isPublic = await NetworkGuard.isPublicDestination(validUri.host)
        .timeout(
      dnsTimeout,
      onTimeout: () =>
          throw TimeoutException('Remote SVG DNS lookup timed out', timeout),
    );
    if (!isPublic) {
      debugPrint('Blocked remote SVG resolving to non-public IP: ${validUri.host}');
      return null;
    }

    final remainingBeforeHttp = deadline.difference(DateTime.now());
    if (remainingBeforeHttp <= Duration.zero) {
      throw TimeoutException('Remote SVG request timed out', timeout);
    }

    final client = http.Client();
    var timedOut = false;
    final deadlineTimer = Timer(remainingBeforeHttp, () {
      timedOut = true;
      client.close();
    });
    try {
      final remainingBeforeHeaders = deadline.difference(DateTime.now());
      if (remainingBeforeHeaders <= Duration.zero) {
        throw TimeoutException('Remote SVG request timed out', timeout);
      }
      final request = http.Request('GET', validUri)
        ..followRedirects = false;
      final streamed =
          await client.send(request).timeout(remainingBeforeHeaders);
      if (streamed.statusCode != 200) {
        return null;
      }
      final contentLength = streamed.contentLength;
      if (contentLength != null && contentLength > maxBytes) {
        debugPrint('Remote SVG Content-Length exceeds max size ($contentLength bytes)');
        return null;
      }

      final builder = BytesBuilder(copy: false);
      final remainingForBody = deadline.difference(DateTime.now());
      if (remainingForBody <= Duration.zero) {
        throw TimeoutException('Remote SVG response body timed out', timeout);
      }
      var sizeExceeded = false;
      await Future<void>(() async {
        await for (final chunk in streamed.stream) {
          if (timedOut) {
            throw TimeoutException('Remote SVG download timed out', timeout);
          }
          if (builder.length + chunk.length > maxBytes) {
            debugPrint('Remote SVG stream exceeded $maxBytes byte limit');
            sizeExceeded = true;
            break;
          }
          builder.add(chunk);
        }
      }).timeout(
        remainingForBody,
        onTimeout: () {
          timedOut = true;
          client.close();
          throw TimeoutException('Remote SVG download timed out', timeout);
        },
      );
      if (sizeExceeded) {
        return null;
      }

      final bytes = builder.takeBytes();
      if (!kIsWeb) {
        try {
          await _svgCache.putFile(urlString, bytes, fileExtension: 'svg');
        } catch (e) {
          debugPrint('Failed to cache downloaded SVG: $e');
        }
      }
      return utf8.decode(bytes);
    } finally {
      deadlineTimer.cancel();
      client.close();
    }
  }

  Future<bool> _loadSvgShapes() async {
    try {
      final svgSource = await _fetchSvgSource();
      if (svgSource == null || !mounted) return false;

      final rawShapes = await compute(
        parseSvgIsolateWithLimits,
        SvgParseRequest(
          svgString: svgSource,
          maxBytes: AppConfig.maxSvgBytes,
          maxShapes: AppConfig.maxSvgShapes,
        ),
      );

      final shapes = <SvgShape>[];
      Rect? combinedBounds;
      final slice = Stopwatch()..start();

      for (final raw in rawShapes) {
        if (slice.elapsedMilliseconds > 8) {
          await Future<void>.delayed(Duration.zero);
          if (!mounted) return false;
          slice.reset();
        }
        final Path parsedPath;
        try {
          parsedPath = parseSvgPathData(raw.pathData);
        } catch (e) {
          debugPrint('Skipping invalid SVG path ${raw.id}: $e');
          continue;
        }
        final bounds = parsedPath.getBounds();
        combinedBounds = combinedBounds == null
            ? bounds
            : combinedBounds.expandToInclude(bounds);

        shapes.add(
          SvgShape(
            id: raw.id,
            pathData: raw.pathData,
            isOutline: raw.isOutline,
            baseColor: Color(raw.baseColorValue),
            strokeColor: raw.strokeColorValue != null
                ? Color(raw.strokeColorValue!)
                : null,
            strokeWidth: raw.strokeWidth,
            parsedPath: parsedPath,
            bounds: bounds,
          ),
        );
      }

      if (rawShapes.isNotEmpty && shapes.isEmpty) {
        throw const FormatException('No valid SVG paths could be parsed.');
      }

      for (final s in shapes) {
        _rasterRects[s.id] = Rect.fromLTRB(
          s.bounds.left.floorToDouble(),
          s.bounds.top.floorToDouble(),
          s.bounds.right.ceilToDouble(),
          s.bounds.bottom.ceilToDouble(),
        );
        _strokesByShape.putIfAbsent(s.id, () => []);
        _fillNotifiers.putIfAbsent(s.id, () => ValueNotifier(0));
        _fillColors.putIfAbsent(s.id, () => s.baseColor);
        _baseColors[s.id] = s.baseColor;
      }

      _blankCanvasRgba = null;

      if (!mounted) return false;
      setState(() {
        _shapes = shapes;
        _combinedBounds = combinedBounds ?? Rect.zero;
      });
      return true;
    } catch (e) {
      debugPrint('Error loading SVG: $e');
      if (mounted) {
        ColoringSnackbar.show(
          context,
          message: 'Could not load illustration.',
          type: ColoringSnackbarType.error,
        );
      }
      return false;
    }
  }

  Future<void> _loadSavedDrawing(SavedArtwork artwork) async {
    try {
      final data = await _storage.loadDrawingJson(artwork);
      if (data == null || !mounted) return;

      final Map<String, dynamic> strokesData = data.containsKey('strokes')
          ? Map<String, dynamic>.from(data['strokes'] as Map)
          : <String, dynamic>{};
      final Map<String, dynamic>? fillColorsData =
          data.containsKey('fillColors')
              ? Map<String, dynamic>.from(data['fillColors'] as Map)
              : null;

      final restored = <String, List<Stroke>>{};
      strokesData.forEach((shapeId, list) {
        final strokes = (list as List)
            .map(
              (item) => Stroke(
                color: Color(item['color'] as int),
                width: (item['width'] as num).toDouble(),
                toolType: (item['brushType'] as String?) ?? 'normal',
                points: (item['points'] as List)
                    .map(
                      (p) => Offset(
                        (p['x'] as num).toDouble(),
                        (p['y'] as num).toDouble(),
                      ),
                    )
                    .toList(),
              ),
            )
            .toList();
        restored[shapeId] = strokes;
      });

      setState(() {
        for (final entry in restored.entries) {
          _strokesByShape[entry.key] = entry.value;
        }
        _cachedPictures.clear();
        _initialSavedFills.clear();
        if (fillColorsData != null) {
          fillColorsData.forEach((shapeId, colorValue) {
            final color = Color(colorValue as int);
            _fillColors[shapeId] = color;
            _initialSavedFills[shapeId] = color;
          });
        }
      });

      final restoredIds = restored.keys.toList();
      for (final shapeId in restoredIds) {
        _rebuildCache(shapeId);
        if ((restored[shapeId]?.length ?? 0) >= _kRasterizeEveryCommits) {
          unawaited(_rasterizeShapeCache(shapeId));
        }
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final n in _fillNotifiers.values) {
          n.value++;
        }
        for (final shapeId in restoredIds) {
          _strokeNotifiers.putIfAbsent(shapeId, () => ValueNotifier(0)).value++;
        }
      });

      final strokeBytes = await _storage.loadStrokeLayerBytes(artwork);
      if (strokeBytes != null && strokeBytes.isNotEmpty) {
        final scale = (data['strokeLayerScale'] as num?)?.toDouble() ?? 1.0;
        final codec = await ui.instantiateImageCodec(strokeBytes);
        final frame = await codec.getNextFrame();
        codec.dispose();
        if (!mounted) {
          frame.image.dispose();
          return;
        }
        _baseStrokeLayer?.dispose();
        _baseStrokeLayer = frame.image;
        _baseLayerScale = scale;
        for (final n in _strokeNotifiers.values) {
          n.value++;
        }
      }

      _scheduleContentRefresh();
    } catch (e) {
      debugPrint('Error restoring saved artwork: $e');
    }
  }

  void _clearPendingFill() {
    _pendingFillShapes.clear();
    _pendingFillPointer = null;
    _pendingFillOrigin = null;
  }

  // ---- 4-Tier GPU Caching Helpers ----

  void _rebuildCache(String shapeId) {
    _cachedPictures[shapeId]?.dispose();
    final strokes = _strokesByShape[shapeId];
    if (strokes == null || strokes.isEmpty) {
      _cachedPictures[shapeId] = null;
      _cachedImages[shapeId]?.dispose();
      _cachedImages[shapeId] = null;
      _bakedStrokeCount[shapeId] = 0;
      _splitCounts[shapeId] = 0;
      _commitCounts[shapeId] = 0;
      return;
    }

    final bakedCount = _bakedStrokeCount[shapeId] ?? 0;
    final cachedImg = _cachedImages[shapeId];

    List<Stroke> strokesToReplay;
    if (cachedImg != null && bakedCount > 0 && bakedCount <= strokes.length) {
      if (bakedCount >= strokes.length) {
        _cachedPictures[shapeId] = null;
        return;
      }
      strokesToReplay = strokes.sublist(bakedCount);
    } else {
      if (bakedCount > strokes.length) {
        _cachedImages[shapeId]?.dispose();
        _cachedImages[shapeId] = null;
        _bakedStrokeCount[shapeId] = 0;
      }
      strokesToReplay = strokes;
    }

    final recorder = ui.PictureRecorder();
    StrokePainter(selectedTool: '', strokes: strokesToReplay)
        .paint(Canvas(recorder), Size.zero);
    _cachedPictures[shapeId] = recorder.endRecording();
  }

  Future<void> _rasterizeShapeCache(String shapeId) async {
    if (_rasterizing.contains(shapeId)) return;

    final rect = _rasterRects[shapeId];
    if (rect == null) return;
    final area = rect.width * rect.height;
    if (area <= 0) return;

    double k = _bakeScale;
    if (area * k * k > _kMaxBakePixels) {
      k = math.sqrt(_kMaxBakePixels / area);
      if (k < _bakeScale / 2) return;
    }
    final w = (rect.width * k).ceil();
    final h = (rect.height * k).ceil();

    final snapshotCount = _strokesByShape[shapeId]?.length ?? 0;

    final compositeRec = ui.PictureRecorder();
    final cc = Canvas(compositeRec)..scale(k);
    final oldImg = _cachedImages[shapeId];
    if (oldImg != null) {
      final oldK = _cachedImageScales[shapeId] ?? 1.0;
      cc.drawImageRect(
        oldImg,
        Rect.fromLTWH(0, 0, oldImg.width.toDouble(), oldImg.height.toDouble()),
        Rect.fromLTWH(0, 0, oldImg.width / oldK, oldImg.height / oldK),
        CachedStrokePainter.imagePaint,
      );
    }
    final currentPic = _cachedPictures[shapeId];
    if (currentPic != null) {
      cc.translate(-rect.left, -rect.top);
      cc.drawPicture(currentPic);
    }
    final compositePic = compositeRec.endRecording();

    _rasterizing.add(shapeId);
    final generation = _resetGeneration;

    try {
      final img = await compositePic.toImage(w, h);
      if (!mounted || _resetGeneration != generation) {
        img.dispose();
        return;
      }

      final currentCount = _strokesByShape[shapeId]?.length ?? 0;
      if (snapshotCount > currentCount) {
        img.dispose();
        _cachedImages[shapeId]?.dispose();
        _cachedImages[shapeId] = null;
        _bakedStrokeCount[shapeId] = 0;
      } else {
        _cachedImages[shapeId]?.dispose();
        _cachedImages[shapeId] = img;
        _cachedImageScales[shapeId] = k;
        _bakedStrokeCount[shapeId] = snapshotCount;
        _splitCounts[shapeId] = 0;
      }

      _rebuildCache(shapeId);
      _strokeNotifiers[shapeId]?.value++;
    } catch (e) {
      debugPrint('Rasterize failed for $shapeId: $e');
    } finally {
      compositePic.dispose();
      _rasterizing.remove(shapeId);
    }
  }

  void _incrementalBakeStroke(String shapeId, Stroke stroke) {
    if (stroke.points.isEmpty) return;
    final recorder = ui.PictureRecorder();
    StrokePainter(selectedTool: '', strokes: [stroke])
        .paint(Canvas(recorder), Size.zero);
    final newPic = recorder.endRecording();

    final existing = _cachedPictures[shapeId];
    if (existing == null) {
      _cachedPictures[shapeId] = newPic;
    } else {
      final merged = ui.PictureRecorder();
      final mc = Canvas(merged);
      mc.drawPicture(existing);
      mc.drawPicture(newPic);
      _cachedPictures[shapeId] = merged.endRecording();
      existing.dispose();
      newPic.dispose();
    }
  }

  bool _isBaseVisible(SvgShape shape) =>
      !shape.isOutline && !_baseHiddenShapes.contains(shape.id);

  double _strokeLayerScaleFor(Rect bounds) {
    final longest = math.max(bounds.right, bounds.bottom);
    if (longest <= 0) return 1.0;
    return math.min(math.max(2.0, _bakeScale), _kStrokeLayerMaxSide / longest);
  }

  Future<({Uint8List bytes, double scale})?> _renderStrokeLayerPng() async {
    final bool hasAnyStrokes = _baseStrokeLayer != null ||
        _strokesByShape.values.any((s) => s.isNotEmpty) ||
        _cachedImages.values.any((i) => i != null);
    if (!hasAnyStrokes) return null;

    final scale = _strokeLayerScaleFor(_combinedBounds);
    final w = (_combinedBounds.right * scale).ceil();
    final h = (_combinedBounds.bottom * scale).ceil();
    if (w <= 0 || h <= 0) return null;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    final clearPaint = Paint()..blendMode = BlendMode.clear;
    for (final shape in _shapes) {
      if (shape.isOutline) continue;
      canvas
        ..save()
        ..clipPath(shape.parsedPath)
        ..drawPath(shape.parsedPath, clearPaint);
      CachedStrokePainter(
        cachedPictures: _cachedPictures,
        cachedImages: _cachedImages,
        shapeId: shape.id,
        imageOrigin: _rasterRects[shape.id]?.topLeft ?? Offset.zero,
        cachedImageScales: _cachedImageScales,
        shapeRect: _rasterRects[shape.id],
        baseLayerGetter: () => _baseStrokeLayer,
        baseLayerScaleGetter: () => _baseLayerScale,
        isBaseVisibleGetter: () => _isBaseVisible(shape),
        activeShapeIdGetter: () => null,
        activeStrokeGetter: () => null,
        useSaveLayer: true,
      ).paint(canvas, Size.zero);
      canvas.restore();
    }

    final picture = recorder.endRecording();
    ui.Image? image;
    try {
      image = await picture.toImage(w, h);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return null;
      return (bytes: data.buffer.asUint8List(), scale: scale);
    } finally {
      picture.dispose();
      image?.dispose();
    }
  }

  void _rebakeIfHeavy(String shapeId) {
    if (_cachedImages[shapeId] != null) return;
    final count = _strokesByShape[shapeId]?.length ?? 0;
    if (count >= _kRasterizeEveryCommits) {
      unawaited(_rasterizeShapeCache(shapeId));
    }
  }

  void _commitStroke(String shapeId, Stroke stroke) {
    _incrementalBakeStroke(shapeId, stroke);
    final commits = (_commitCounts[shapeId] ?? 0) + 1;
    _commitCounts[shapeId] = commits;
    if (commits % _kFlattenEveryCommits == 0) {
      _rebuildCache(shapeId);
    }
    if (commits % _kRasterizeEveryCommits == 0) {
      unawaited(_rasterizeShapeCache(shapeId));
    }
  }

  void _autoSplitActiveStroke(String shapeId) {
    final list = _strokesByShape[shapeId];
    if (list == null || list.isEmpty) return;
    final segment = list.last;
    if (segment.points.length < 2) return;

    _incrementalBakeStroke(shapeId, segment);

    final splits = (_splitCounts[shapeId] ?? 0) + 1;
    _splitCounts[shapeId] = splits;
    if (splits % 5 == 0) {
      _rebuildCache(shapeId);
      unawaited(_rasterizeShapeCache(shapeId));
    }

    final continuation = Stroke(
      points: [segment.points.last],
      color: segment.color,
      width: segment.width,
      toolType: segment.toolType,
    );
    list.add(continuation);
    _currentActiveStroke = continuation;

    final last = _undoStack.isNotEmpty ? _undoStack.last : null;
    if (last is StrokeAction &&
        last.shapeId == shapeId &&
        last.strokes.contains(segment)) {
      last.strokes.add(continuation);
    } else {
      _undoStack.add(StrokeAction(shapeId: shapeId, stroke: continuation));
      if (_undoStack.length > _kUndoLimit) _undoStack.removeAt(0);
    }
  }

  // ---- Drawing & Fill Actions ----

  void _startStroke(String shapeId, Offset point) {
    final list = _strokesByShape.putIfAbsent(shapeId, () => []);

    final String toolType = switch (_selectedTool) {
      'eraser' => 'eraser',
      'marker' => 'marker',
      'pencil' => 'normal',
      'brush' => 'brush',
      'glitter' => 'glitter',
      _ => 'normal',
    };

    final newStroke = Stroke(
      points: [point],
      color: _brushColor,
      width: _brushWidth,
      toolType: toolType,
    );

    list.add(newStroke);
    _undoStack.add(StrokeAction(shapeId: shapeId, stroke: newStroke));
    if (_undoStack.length > _kUndoLimit) _undoStack.removeAt(0);
    _redoStack.clear();

    _currentActiveStroke = newStroke;
    _currentActiveShapeId = shapeId;
  }

  void _appendStrokePoint(String shapeId, Offset point) {
    final list = _strokesByShape[shapeId];
    if (list == null || list.isEmpty) return;
    final pts = list.last.points;
    if (pts.isNotEmpty && (pts.last - point).distanceSquared < 4.0) return;
    pts.add(point);
    if (pts.length >= _kAutoSplitThreshold) {
      _autoSplitActiveStroke(shapeId);
    }
  }

  void _cancelCurrentStroke() {
    if (_currentActiveStroke != null && _currentActiveShapeId != null) {
      final sid = _currentActiveShapeId!;
      final strokes = _strokesByShape[sid];
      if (strokes != null) {
        strokes.remove(_currentActiveStroke);
        _strokeNotifiers[sid]?.value++;
      }

      final last = _undoStack.isNotEmpty ? _undoStack.last : null;
      if (last is StrokeAction && last.strokes.remove(_currentActiveStroke)) {
        if (last.strokes.isEmpty) _undoStack.removeLast();
      }

      _currentActiveStroke = null;
      _currentActiveShapeId = null;
    }
  }

  void _applyBucketFill(SvgShape shape) {
    if (shape.isOutline) return;

    final oldColor = _fillColors[shape.id] ?? shape.baseColor;
    final newColor = _brushColor;

    final clearedStrokes = List<Stroke>.from(_strokesByShape[shape.id] ?? []);
    _strokesByShape[shape.id]?.clear();
    _rebuildCache(shape.id);
    final bool hidBaseLayer =
        _baseStrokeLayer != null && _baseHiddenShapes.add(shape.id);

    _fillColors[shape.id] = newColor;
    _fillNotifiers[shape.id]?.value++;
    _strokeNotifiers[shape.id]?.value++;

    _undoStack.add(
      FillAction(
        shapeId: shape.id,
        oldColor: oldColor,
        newColor: newColor,
        clearedStrokes: clearedStrokes,
        hidBaseLayer: hidBaseLayer,
      ),
    );
    if (_undoStack.length > _kUndoLimit) _undoStack.removeAt(0);
    _redoStack.clear();

    _hasVisibleContent = true;
    _refreshHeader();
  }

  void _scheduleRepaint() {
    if (!mounted || _currentActiveShapeId == null) return;
    final sid = _currentActiveShapeId!;
    final now = DateTime.now();
    final timeSinceLast = _lastRepaint == null
        ? const Duration(milliseconds: 100)
        : now.difference(_lastRepaint!);

    if (timeSinceLast.inMilliseconds >= 16) {
      _lastRepaint = now;
      _strokeNotifiers[sid]?.value++;
    } else {
      if (_repaintTimer?.isActive ?? false) return;
      _repaintTimer = Timer(
        Duration(milliseconds: 16 - timeSinceLast.inMilliseconds),
        () {
          if (mounted && _currentActiveShapeId != null) {
            _lastRepaint = DateTime.now();
            _strokeNotifiers[_currentActiveShapeId!]?.value++;
          }
        },
      );
    }
  }

  // ---- Smart Save Enable & Blank Detection ----

  bool _strokeRendersVisibly(Stroke s) => s.points.length >= 2;

  bool _isEraserStroke(Stroke s) => s.toolType == 'eraser';

  bool _hasAnyFillChange() {
    for (final entry in _fillColors.entries) {
      final initial = _initialSavedFills[entry.key] ??
          _baseColors[entry.key] ??
          const Color(0xFFFFFFFF);
      if (entry.value != initial) return true;
    }
    return false;
  }

  bool _hasAnyVisibleStroke() =>
      _baseStrokeLayer != null ||
      _strokesByShape.values.any(
        (list) => list.any(_strokeRendersVisibly),
      );

  bool get _canSaveArtwork =>
      _hasBeenReset ||
      _hasAnyFillChange() ||
      (_hasVisibleContent && _hasAnyVisibleStroke());

  void _updateContentAfterStroke(Stroke stroke) {
    if (_isEraserStroke(stroke)) {
      _scheduleContentRefresh();
    } else if (_strokeRendersVisibly(stroke) && !_hasVisibleContent) {
      _hasVisibleContent = true;
    }
  }

  void _scheduleContentRefresh() {
    _contentRefreshTimer?.cancel();
    _contentRefreshTimer = Timer(_kContentRefreshDelay, () {
      if (mounted) _refreshHasVisibleContent();
    });
  }

  Future<void> _refreshHasVisibleContent() async {
    final seq = ++_contentCheckSeq;
    final visibleStrokes = _strokesByShape.values
        .expand((l) => l)
        .where(_strokeRendersVisibly)
        .toList();

    bool result;
    if (visibleStrokes.isEmpty) {
      result = _baseStrokeLayer != null;
    } else if (!visibleStrokes.any(_isEraserStroke)) {
      result = true;
    } else {
      try {
        result = !(await _canvasMatchesBlank());
      } catch (e) {
        result = true;
      }
    }

    if (!mounted || seq != _contentCheckSeq) return;
    if (result != _hasVisibleContent) {
      _hasVisibleContent = result;
      _refreshHeader();
    }
  }

  Future<({Uint8List rgba, int width, int height})?> _renderCanvasRgba({
    required double size,
    required bool includeStrokes,
  }) async {
    final bounds = _combinedBounds;
    final contentW = bounds.width == 0 ? 1.0 : bounds.width;
    final contentH = bounds.height == 0 ? 1.0 : bounds.height;

    final scaleX = size / contentW;
    final scaleY = size / contentH;
    double scale = math.min(scaleX, scaleY) - 0.05;
    if (scale <= 0) scale = 0.01;

    final scaledW = contentW * scale;
    final scaledH = contentH * scale;
    final dx = (size - scaledW) / 2 - (bounds.left * scale);
    final dy = (size - scaledH) / 2 - (bounds.top * scale);

    final pixelSize = size.round();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size, size),
      Paint()..color = Colors.white,
    );
    canvas
      ..save()
      ..translate(dx, dy)
      ..scale(scale);

    for (final shape in _shapes) {
      FillPainter(
        path: shape.parsedPath,
        fillColor: _fillColors[shape.id] ?? Colors.transparent,
      ).paint(canvas, Size.zero);
      if (includeStrokes && !shape.isOutline) {
        CachedStrokePainter(
          cachedPictures: _cachedPictures,
          cachedImages: _cachedImages,
          shapeId: shape.id,
          clipPath: shape.parsedPath,
          imageOrigin: _rasterRects[shape.id]?.topLeft ?? Offset.zero,
          cachedImageScales: _cachedImageScales,
          shapeRect: _rasterRects[shape.id],
          baseLayerGetter: () => _baseStrokeLayer,
          baseLayerScaleGetter: () => _baseLayerScale,
          isBaseVisibleGetter: () => _isBaseVisible(shape),
          activeShapeIdGetter: () => null,
          activeStrokeGetter: () => null,
          useSaveLayer: true,
        ).paint(canvas, Size.zero);
      }
    }
    OutlineOverlayPainter(shapes: _shapes).paint(canvas, Size.zero);
    canvas.restore();

    final picture = recorder.endRecording();
    ui.Image? image;
    try {
      image = await picture.toImage(pixelSize, pixelSize);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      return (
        rgba: data.buffer.asUint8List(),
        width: image.width,
        height: image.height,
      );
    } finally {
      picture.dispose();
      image?.dispose();
    }
  }

  Future<bool> _canvasMatchesBlank() async {
    const double checkSize = 200.0;
    if (_blankCanvasRgba == null) {
      final blank = await _renderCanvasRgba(
        size: checkSize,
        includeStrokes: false,
      );
      if (blank == null) return false;
      _blankCanvasRgba = blank.rgba;
      _blankCanvasWidth = blank.width;
      _blankCanvasHeight = blank.height;
    }

    final current = await _renderCanvasRgba(
      size: checkSize,
      includeStrokes: true,
    );
    if (current == null ||
        current.width != _blankCanvasWidth ||
        current.height != _blankCanvasHeight) {
      return false;
    }

    final a = _blankCanvasRgba!;
    final b = current.rgba;
    if (a.length != b.length) return false;

    int differingPixels = 0;
    final allowed = (_blankCanvasWidth * _blankCanvasHeight) ~/ 2000;
    for (int i = 0; i < a.length; i += 4) {
      if ((a[i] - b[i]).abs() > 3 ||
          (a[i + 1] - b[i + 1]).abs() > 3 ||
          (a[i + 2] - b[i + 2]).abs() > 3) {
        if (++differingPixels > allowed) return false;
      }
    }
    return true;
  }

  // ---- Undo / Redo / Reset / Zoom ----

  void _undo() {
    if (_undoStack.isEmpty) return;
    final lastAction = _undoStack.removeLast();
    if (lastAction is StrokeAction) {
      final strokes = _strokesByShape[lastAction.shapeId];
      if (strokes != null && strokes.isNotEmpty) {
        for (final piece in lastAction.strokes.reversed) {
          if (strokes.isNotEmpty && identical(strokes.last, piece)) {
            strokes.removeLast();
          } else {
            strokes.remove(piece);
          }
        }
        _rebuildCache(lastAction.shapeId);
        _rebakeIfHeavy(lastAction.shapeId);
        _strokeNotifiers[lastAction.shapeId]?.value++;
      }
      _redoStack.add(lastAction);
    } else if (lastAction is FillAction) {
      _fillColors[lastAction.shapeId] = lastAction.oldColor;
      _fillNotifiers[lastAction.shapeId]?.value++;
      if (lastAction.clearedStrokes.isNotEmpty) {
        _strokesByShape[lastAction.shapeId] =
            List<Stroke>.from(lastAction.clearedStrokes);
        _rebuildCache(lastAction.shapeId);
        _rebakeIfHeavy(lastAction.shapeId);
        _strokeNotifiers[lastAction.shapeId]?.value++;
      }
      if (lastAction.hidBaseLayer) {
        _baseHiddenShapes.remove(lastAction.shapeId);
        _strokeNotifiers[lastAction.shapeId]?.value++;
      }
      _redoStack.add(lastAction);
    }
    _selectionVersion.value++;
    _refreshHeader();
    _scheduleContentRefresh();
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    final action = _redoStack.removeLast();
    if (action is StrokeAction) {
      _strokesByShape[action.shapeId]?.addAll(action.strokes);
      _rebuildCache(action.shapeId);
      _rebakeIfHeavy(action.shapeId);
      _strokeNotifiers[action.shapeId]?.value++;
    } else if (action is FillAction) {
      _fillColors[action.shapeId] = action.newColor;
      _fillNotifiers[action.shapeId]?.value++;
      if (action.clearedStrokes.isNotEmpty) {
        _strokesByShape[action.shapeId]?.clear();
        _rebuildCache(action.shapeId);
        _strokeNotifiers[action.shapeId]?.value++;
      }
      if (action.hidBaseLayer) {
        _baseHiddenShapes.add(action.shapeId);
        _strokeNotifiers[action.shapeId]?.value++;
      }
    }
    _undoStack.add(action);
    if (_undoStack.length > _kUndoLimit) _undoStack.removeAt(0);
    _selectionVersion.value++;
    _refreshHeader();
    _scheduleContentRefresh();
  }

  void _reset() {
    for (final pic in _cachedPictures.values) {
      pic?.dispose();
    }
    for (final img in _cachedImages.values) {
      img?.dispose();
    }
    _baseStrokeLayer?.dispose();
    _baseStrokeLayer = null;
    _baseHiddenShapes.clear();
    _resetGeneration++;
    _rasterizing.clear();
    _strokesByShape.clear();
    _cachedPictures.clear();
    _cachedImages.clear();
    _bakedStrokeCount.clear();
    _splitCounts.clear();
    _commitCounts.clear();
    _undoStack.clear();
    _redoStack.clear();
    _contentCheckSeq++;
    _hasVisibleContent = false;

    _fillColors
      ..clear()
      ..addAll(_baseColors);

    for (final n in _strokeNotifiers.values) {
      n.value++;
    }
    for (final n in _fillNotifiers.values) {
      n.value++;
    }
    _selectionVersion.value++;

    if (_activeSavedArtwork != null) {
      _hasBeenReset = true;
    }

    setState(() {});

    if (_activeSavedArtwork != null) {
      ColoringSnackbar.show(
        context,
        message: 'Canvas cleared. Tap Save to update your saved artwork.',
        type: ColoringSnackbarType.info,
      );
    }
  }

  void _zoomIn() => _zoomBy(0.25);
  void _zoomOut() => _zoomBy(-0.25);

  void _resetZoom() {
    HapticFeedback.selectionClick();
    _transformationController.value = Matrix4.identity();
    _refreshHeader();
  }

  void _zoomBy(double step) {
    final current = _transformationController.value;
    final currentScale = current.getMaxScaleOnAxis();
    final newScale = (currentScale + step).clamp(1.0, _kMaxZoom);
    if (newScale == currentScale) return;

    final Matrix4 next;
    if (newScale <= 1.0) {
      next = Matrix4.identity();
    } else {
      final box = _viewportKey.currentContext?.findRenderObject() as RenderBox?;
      final center = box == null || !box.hasSize
          ? Offset.zero
          : box.size.center(Offset.zero);
      final factor = newScale / currentScale;
      next = Matrix4.identity()
        ..translateByDouble(center.dx, center.dy, 0, 1)
        ..scaleByDouble(factor, factor, 1, 1)
        ..translateByDouble(-center.dx, -center.dy, 0, 1)
        ..multiply(current);
    }

    _transformationController.value = next;
    _refreshHeader();
  }

  // ---- Save & Export ----

  Future<void> _saveArtwork({bool popAfterSave = false}) async {
    if (_isSavingArtwork) return;
    setState(() => _isSavingArtwork = true);
    HapticFeedback.lightImpact();

    try {
      final strokeLayer = await _renderStrokeLayerPng();

      final fillColorsJson = <String, dynamic>{};
      for (final entry in _fillColors.entries) {
        final base = _baseColors[entry.key] ?? const Color(0xFFFFFFFF);
        if (entry.value != base) {
          fillColorsJson[entry.key] = entry.value.toARGB32();
        }
      }

      final drawingData = <String, dynamic>{
        'strokes': <String, dynamic>{},
        'fillColors': fillColorsJson,
        if (strokeLayer != null) 'strokeLayerScale': strokeLayer.scale,
      };

      final double exportSize = AppConfig.exportSize;
      final screenshotController = ScreenshotController();
      final Uint8List previewBytes =
          await screenshotController.captureFromWidget(
        Material(
          color: Colors.transparent,
          child: _buildExportWidget(size: exportSize),
        ),
        pixelRatio: AppConfig.exportPixelRatio,
        targetSize: Size(exportSize, exportSize),
      );

      final saved = await _storage.saveArtwork(
        template: widget.template,
        existingArtworkId: _activeSavedArtwork?.id,
        drawingJson: drawingData,
        strokeLayerPngBytes: strokeLayer?.bytes,
        previewPngBytes: previewBytes,
      );

      if (!mounted) return;
      _activeSavedArtwork = saved;
      _hasBeenReset = false;
      _initialSavedFills
        ..clear()
        ..addEntries(
          _fillColors.entries.where((e) {
            final base = _baseColors[e.key] ?? const Color(0xFFFFFFFF);
            return e.value != base;
          }),
        );
      setState(() => _isSavingArtwork = false);

      try {
        await ref.read(artworksProvider.notifier).refresh();
      } catch (e) {
        debugPrint('Failed to refresh artwork library after save: $e');
      }
      if (!mounted) return;

      ColoringSnackbar.show(
        context,
        message: 'Artwork saved!',
        type: ColoringSnackbarType.success,
      );

      if (popAfterSave) {
        Navigator.pop(context, true);
        return;
      }

      await Navigator.push(
        context,
        DabbleMotion.route(
          (_) => ColoredImagePreviewScreen(
            artwork: saved,
            previewBytes: previewBytes,
            storageRepository: _storage,
            exportService: _exportOverride ?? ref.read(exportServiceProvider),
            shareService: _shareOverride ?? ref.read(shareServiceProvider),
            onOpenArtwork: (selectedArtwork) {
              Navigator.pushReplacement(
                context,
                DabbleMotion.route(
                  (_) => SvgPaintScreen(
                    template: ColoringTemplate(
                      id: selectedArtwork.templateId,
                      title: selectedArtwork.title,
                      svgSource: selectedArtwork.svgSource,
                      isAssetSvg: selectedArtwork.isAssetSvg,
                    ),
                    existingArtwork: selectedArtwork,
                    storageRepository: widget.storageRepository,
                    exportService: widget.exportService,
                    shareService: widget.shareService,
                  ),
                ),
              );
            },
          ),
        ),
      );
    } catch (e) {
      debugPrint('Failed to save artwork: $e');
      if (!mounted) return;
      setState(() => _isSavingArtwork = false);
      ColoringSnackbar.show(
        context,
        message: 'Could not save artwork. Please try again.',
        type: ColoringSnackbarType.error,
      );
    }
  }

  Widget _buildExportWidget({
    required double size,
    bool includeStrokes = true,
    bool includeWatermark = true,
  }) {
    final bounds = _combinedBounds;
    final contentW = bounds.width == 0 ? 1.0 : bounds.width;
    final contentH = bounds.height == 0 ? 1.0 : bounds.height;

    final scaleX = size / contentW;
    final scaleY = size / contentH;
    double scale = math.min(scaleX, scaleY) - 0.05;
    if (scale <= 0) scale = 0.01;

    final scaledW = contentW * scale;
    final scaledH = contentH * scale;
    final dx = (size - scaledW) / 2 - (bounds.left * scale);
    final dy = (size - scaledH) / 2 - (bounds.top * scale);

    return SizedBox(
      width: size,
      height: size,
      child: Container(
        color: Colors.white,
        child: Stack(
          children: [
            Transform(
              transform: Matrix4.identity()
                ..translateByDouble(dx, dy, 0, 1)
                ..scaleByDouble(scale, scale, 1, 1),
              child: Stack(
                children: [
                  for (final shape in _shapes) ...[
                    CustomPaint(
                      painter: FillPainter(
                        path: shape.parsedPath,
                        fillColor: _fillColors[shape.id] ?? Colors.transparent,
                      ),
                    ),
                    if (includeStrokes && !shape.isOutline)
                      CustomPaint(
                        painter: CachedStrokePainter(
                          cachedPictures: _cachedPictures,
                          cachedImages: _cachedImages,
                          shapeId: shape.id,
                          clipPath: shape.parsedPath,
                          imageOrigin:
                              _rasterRects[shape.id]?.topLeft ?? Offset.zero,
                          cachedImageScales: _cachedImageScales,
                          shapeRect: _rasterRects[shape.id],
                          baseLayerGetter: () => _baseStrokeLayer,
                          baseLayerScaleGetter: () => _baseLayerScale,
                          isBaseVisibleGetter: () => _isBaseVisible(shape),
                          activeShapeIdGetter: () => null,
                          activeStrokeGetter: () => null,
                          useSaveLayer: true,
                        ),
                      ),
                  ],
                  CustomPaint(
                    painter: OutlineOverlayPainter(shapes: _shapes),
                  ),
                ],
              ),
            ),
            if (includeWatermark)
              Positioned(
                bottom: 16,
                right: 20,
                child: Opacity(
                  opacity: 0.85,
                  child: Text(
                    AppConfig.watermarkText,
                    style: TextStyle(
                      fontSize: size * (9 / 400),
                      fontWeight: FontWeight.w400,
                      fontFamily: 'Fredoka',
                      color: AppColors.coloringWatermark,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---- Modals & Dialogs ----

  Future<bool> _showExitDialog() async {
    final scheme = Theme.of(context).colorScheme;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Save Your Work?',
          style: TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
        content: Text(
          'You have unsaved colors on your canvas. Would you like to save before leaving?',
          style: TextStyle(
            fontFamily: 'Inter',
            color: scheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(ctx, true);
            },
            child: Text(
              "Don't Save",
              style: TextStyle(
                fontFamily: 'Fredoka',
                color: scheme.onSurface,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              HapticFeedback.lightImpact();
              Navigator.pop(ctx, false);
              await _saveArtwork(popAfterSave: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
            ),
            child: const Text(
              'Save & Exit',
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<bool> _showResetWarningDialog() async {
    final scheme = Theme.of(context).colorScheme;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        title: Text(
          'Reset Artwork?',
          style: TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 22,
            fontWeight: FontWeight.w500,
            color: scheme.primary,
          ),
        ),
        content: Text(
          'This will clear all colors and brush strokes on this page.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 15,
            color: scheme.onSurface,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(ctx, false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showBrushSizePicker(
    BuildContext context,
    SizingInformation sizingInformation,
  ) {
    HapticFeedback.lightImpact();
    final isDesktop =
        sizingInformation.deviceScreenType == DeviceScreenType.desktop;
    final content = BrushSizePickerContent(
      initialWidth: _brushWidth,
      brushColor: _brushColor,
      isEraser: _selectedTool == 'eraser',
      onApply: (width) => setState(() => _brushWidth = width),
    );

    if (isDesktop) {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: content,
          ),
        ),
      );
    } else {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => content,
      );
    }
  }

  void _onToolSelected(String tool) {
    switch (tool) {
      case 'eraser':
        _brushWidth = 18;
        _brushColor = const Color(0xFFFFFFFF);
        setState(() => _selectedTool = tool);
        break;
      case 'marker':
        _brushWidth = 18;
        setState(() => _selectedTool = tool);
        break;
      case 'pencil':
        _brushWidth = 5;
        setState(() => _selectedTool = tool);
        break;
      case 'brush':
        _brushWidth = 10;
        setState(() => _selectedTool = tool);
        break;
      case 'glitter':
        _brushWidth = 14;
        setState(() => _selectedTool = tool);
        break;
      case 'bucket_fill':
        setState(() => _selectedTool = tool);
        break;
    }
  }

  // ---- Build ----

  @override
  void dispose() {
    for (final pic in _cachedPictures.values) {
      pic?.dispose();
    }
    _cachedPictures.clear();
    for (final img in _cachedImages.values) {
      img?.dispose();
    }
    _cachedImages.clear();
    _baseStrokeLayer?.dispose();
    _baseStrokeLayer = null;
    _repaintTimer?.cancel();
    _contentRefreshTimer?.cancel();
    for (final n in _strokeNotifiers.values) {
      n.dispose();
    }
    for (final n in _fillNotifiers.values) {
      n.dispose();
    }
    _selectionVersion.dispose();
    _headerVersion.dispose();
    _totalActivePointers.dispose();
    _transformationController.dispose();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, sizingInformation) {
        final isDesktop =
            sizingInformation.deviceScreenType == DeviceScreenType.desktop;
        final isTablet =
            sizingInformation.deviceScreenType == DeviceScreenType.tablet;

          final paperColor = ref.watch(
            studioPreferencesProvider.select((s) => s.paperGrain.paperColor),
          );
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final ext = DabbleThemeExtension.of(context);

          return PopScope(
            canPop: !_isSavingArtwork && !_canSaveArtwork,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop || _isSavingArtwork) return;
              final shouldExit = await _showExitDialog();
              if (shouldExit && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              decoration: BoxDecoration(
                gradient: isDark
                    ? ext.screenGradient
                    : LinearGradient(
                        colors: [AppColors.canvasDeskTop, paperColor],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
              ),
            child: OrientationBuilder(
              builder: (context, orientation) {
                final isLandscape = orientation == Orientation.landscape;

                return Scaffold(
                  backgroundColor: Colors.transparent,
                  body: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _StudioDotGridPainter(
                              dotColor: isDark
                                  ? AppColors.darkOutlineVariant
                                      .withValues(alpha: 0.55)
                                  : AppColors.canvasDeskGrid
                                      .withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                      ),
                      SafeArea(
                        child: Stack(
                          children: [
                            ExcludeFocus(
                              excluding: _loadingImage || _isSavingArtwork,
                              child: BlockSemantics(
                                blocking: _loadingImage || _isSavingArtwork,
                                child: Column(
                                  children: [
                                    ValueListenableBuilder<int>(
                                      valueListenable: _headerVersion,
                                      builder: (context, _, _) => AbsorbPointer(
                                        absorbing: _isSavingArtwork,
                                        child: _buildHeader(isTablet: isTablet),
                                      ),
                                    ),
                                    Expanded(
                                      child: isLandscape
                                          ? Row(
                                              children: [
                                                AbsorbPointer(
                                                  absorbing: _isSavingArtwork,
                                                  child: LandscapeToolRail(
                                                    selectedTool: _selectedTool,
                                                    isDesktop: isDesktop,
                                                    selectedColor: _brushColor,
                                                    brushWidth: _brushWidth,
                                                    onToolSelected:
                                                        _onToolSelected,
                                                    onWidthAdjustment: () =>
                                                        _showBrushSizePicker(
                                                      context,
                                                      sizingInformation,
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: DabbleFadeSlideIn(
                                                    offsetY: 8.0,
                                                    duration: const Duration(
                                                      milliseconds: 320,
                                                    ),
                                                    child:
                                                        _buildCanvasViewport(),
                                                  ),
                                                ),
                                                AbsorbPointer(
                                                  absorbing: _isSavingArtwork,
                                                  child: LandscapeColorRail(
                                                    selectedTool: _selectedTool,
                                                    selectedColor: _brushColor,
                                                    onColorSelected: (color) =>
                                                        setState(
                                                      () => _brushColor = color,
                                                    ),
                                                    onToolSelected:
                                                        _onToolSelected,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : Column(
                                              children: [
                                                Expanded(
                                                  child: DabbleFadeSlideIn(
                                                    offsetY: 8.0,
                                                    duration: const Duration(
                                                      milliseconds: 320,
                                                    ),
                                                    child:
                                                        _buildCanvasViewport(),
                                                  ),
                                                ),
                                                AbsorbPointer(
                                                  absorbing: _isSavingArtwork,
                                                  child:
                                                      DrawingToolsAndPaletteWidget(
                                                    selectedTool: _selectedTool,
                                                    selectedColor: _brushColor,
                                                    isDesktop: isDesktop,
                                                    brushWidth: _brushWidth,
                                                    onToolSelected:
                                                        _onToolSelected,
                                                    onColorSelected: (color) =>
                                                        setState(
                                                      () => _brushColor = color,
                                                    ),
                                                    onWidthAdjustment: () =>
                                                        _showBrushSizePicker(
                                                      context,
                                                      sizingInformation,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_loadingImage)
                              Semantics(
                                container: true,
                                liveRegion: true,
                                label: 'Loading illustration',
                                child: Container(
                                  color: AppColors.canvasDeskBottom
                                      .withValues(alpha: 0.88),
                                  child: const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularProgressIndicator(
                                          color: AppColors.primary,
                                        ),
                                        SizedBox(height: 12),
                                        Text(
                                          'Loading illustration...',
                                          style: TextStyle(
                                            fontFamily: 'Fredoka',
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                            color:
                                                AppColors.textHighEmphasisLight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (_isSavingArtwork)
                              _SavingArtworkOverlay(
                                title: widget.template.title,
                                artworkPreview: _buildExportWidget(
                                  size: 232,
                                  includeStrokes: true,
                                  includeWatermark: false,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader({required bool isTablet}) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.darkSurfaceContainer : AppColors.dockSurface;
    final double iconSize = isTablet ? 24.0 : 21.0;
    final bool saveDisabled = _isSavingArtwork || !_canSaveArtwork;
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    final zoomPercent = (currentScale * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          _StudioIconSurface(
            child: IconButton(
              tooltip: 'Back',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              onPressed: _isSavingArtwork
                  ? null
                  : () async {
                      HapticFeedback.lightImpact();
                      if (!_canSaveArtwork) {
                        Navigator.pop(context);
                      } else {
                        final exit = await _showExitDialog();
                        if (exit && mounted) {
                          Navigator.pop(context);
                        }
                      }
                    },
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: scheme.onSurface,
                size: iconSize - 2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: ext.hairlineBorder),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black
                          .withValues(alpha: isDark ? 0.28 : 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        toggled: _panMode,
                        child: IconButton(
                          tooltip: _panMode ? 'Switch to Draw' : 'Pan Canvas',
                          constraints:
                              const BoxConstraints(minWidth: 48, minHeight: 48),
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            backgroundColor: _panMode
                                ? scheme.primaryContainer
                                : Colors.transparent,
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            setState(() => _panMode = !_panMode);
                          },
                          icon: Icon(
                            _panMode
                                ? Icons.pan_tool_rounded
                                : Icons.pan_tool_outlined,
                            size: iconSize - 1,
                            color: _panMode
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Zoom Out',
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        padding: EdgeInsets.zero,
                        onPressed: currentScale <= 1.0 ? null : _zoomOut,
                        icon: Icon(
                          Icons.zoom_out_rounded,
                          size: iconSize,
                          color: currentScale <= 1.0
                              ? scheme.onSurfaceVariant.withValues(alpha: 0.35)
                              : scheme.onSurface,
                        ),
                      ),
                      if (currentScale > 1.01)
                        Semantics(
                          button: true,
                          label: 'Reset zoom from $zoomPercent percent',
                          excludeSemantics: true,
                          child: Tooltip(
                            message: 'Reset Zoom',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: _resetZoom,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      '$zoomPercent%',
                                      style: TextStyle(
                                        fontFamily: 'Fredoka',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else if (isTablet)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '$zoomPercent%',
                            style: TextStyle(
                              fontFamily: 'Fredoka',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: 'Zoom In',
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        padding: EdgeInsets.zero,
                        onPressed: currentScale >= _kMaxZoom ? null : _zoomIn,
                        icon: Icon(
                          Icons.zoom_in_rounded,
                          size: iconSize,
                          color: currentScale >= _kMaxZoom
                              ? scheme.onSurfaceVariant.withValues(alpha: 0.35)
                              : scheme.onSurface,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 20,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        color: ext.hairlineBorder,
                      ),
                      IconButton(
                        tooltip: 'Undo',
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        padding: EdgeInsets.zero,
                        onPressed: _undoStack.isEmpty
                            ? null
                            : () {
                                HapticFeedback.lightImpact();
                                _undo();
                              },
                        icon: Icon(
                          Icons.undo_rounded,
                          size: iconSize,
                          color: _undoStack.isNotEmpty
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant.withValues(alpha: 0.35),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Redo',
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        padding: EdgeInsets.zero,
                        onPressed: _redoStack.isEmpty
                            ? null
                            : () {
                                HapticFeedback.lightImpact();
                                _redo();
                              },
                        icon: Icon(
                          Icons.redo_rounded,
                          size: iconSize,
                          color: _redoStack.isNotEmpty
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant.withValues(alpha: 0.35),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Reset',
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        padding: EdgeInsets.zero,
                        onPressed: () async {
                          HapticFeedback.lightImpact();
                          final confirm = await _showResetWarningDialog();
                          if (confirm) _reset();
                        },
                        icon: Icon(
                          Icons.restart_alt_rounded,
                          size: iconSize,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: saveDisabled ? surfaceColor : scheme.primary,
              shape: BoxShape.circle,
              border: Border.all(
                color: saveDisabled ? ext.hairlineBorder : scheme.primary,
              ),
              boxShadow: [
                BoxShadow(
                  color: (saveDisabled
                          ? scheme.onPrimaryContainer
                          : scheme.primary)
                      .withValues(alpha: saveDisabled ? 0.06 : 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: IconButton(
              tooltip: 'Save',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              onPressed: saveDisabled ? null : () => _saveArtwork(),
              icon: _isSavingArtwork
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: scheme.primary,
                      ),
                    )
                  : Icon(
                      Icons.save_alt_rounded,
                      size: iconSize,
                      color: saveDisabled
                          ? scheme.onSurfaceVariant.withValues(alpha: 0.4)
                          : scheme.onPrimary,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCanvasViewport() {
    if (_loadFailed && !_loadingImage) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.dockSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.dockBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.onPrimaryLight.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.broken_image_outlined,
                size: 40,
                color: AppColors.textMediumEmphasisLight,
              ),
              const SizedBox(height: 12),
              const Text(
                'Could not load this coloring page',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textHighEmphasisLight,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _initializeCanvas,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        Semantics(
          container: true,
          label: '${widget.template.title} coloring canvas',
          child: AbsorbPointer(
            absorbing: _isSavingArtwork,
            child: Listener(
              key: _viewportKey,
            onPointerDown: (event) {
              _totalActivePointers.value++;
              if (_pendingFillPointer != null &&
                  _pendingFillPointer != event.pointer) {
                _clearPendingFill();
              }
            },
            onPointerUp: (_) {
              _totalActivePointers.value =
                  (_totalActivePointers.value - 1).clamp(0, 999);
            },
            onPointerCancel: (_) {
              _totalActivePointers.value =
                  (_totalActivePointers.value - 1).clamp(0, 999);
            },
            child: ValueListenableBuilder<int>(
              valueListenable: _totalActivePointers,
              builder: (_, pointerCount, canvasChild) => InteractiveViewer(
                transformationController: _transformationController,
                maxScale: _kMaxZoom,
                minScale: 0.5,
                panEnabled: _panMode || pointerCount > 1,
                scaleEnabled: true,
                onInteractionEnd: (_) => _refreshHeader(),
                child: canvasChild!,
              ),
              child: MouseRegion(
                cursor: _panMode
                    ? SystemMouseCursors.grab
                    : _selectedTool == 'bucket_fill'
                        ? SystemMouseCursors.click
                        : SystemMouseCursors.basic,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double squareSide =
                        (math.min(constraints.maxWidth, constraints.maxHeight) -
                                20)
                            .clamp(0.0, double.infinity);

                    final bounds = _combinedBounds;
                    final double contentW =
                        bounds.width == 0 ? 1.0 : bounds.width;
                    final double contentH =
                        bounds.height == 0 ? 1.0 : bounds.height;

                    final scaleX = squareSide / contentW;
                    final scaleY = squareSide / contentH;
                    double scale = math.min(scaleX, scaleY) - 0.05;
                    if (scale <= 0) scale = 0.01;

                    if (scale > 0) {
                      _bakeScale =
                          2 * scale * MediaQuery.devicePixelRatioOf(context);
                    }

                    final scaledW = contentW * scale;
                    final scaledH = contentH * scale;
                    final dx = (squareSide - scaledW) / 2 - (bounds.left * scale);
                    final dy = (squareSide - scaledH) / 2 - (bounds.top * scale);

                    return Center(
                      child: Container(
                        width: squareSide,
                        height: squareSide,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.dockBorder,
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.onPrimaryLight
                                  .withValues(alpha: 0.09),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                            BoxShadow(
                              color: AppColors.onPrimaryLight
                                  .withValues(alpha: 0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: Listener(
                            onPointerDown: (_) {
                              if (_panMode) return;
                              _activePointers++;
                              if (_activePointers > 1) {
                                _cancelCurrentStroke();
                              }
                            },
                            onPointerUp: (_) => _handleCanvasPointerEnd(),
                            onPointerCancel: (_) => _handleCanvasPointerEnd(),
                            child: ClipRect(
                              child: OverflowBox(
                                alignment: Alignment.topLeft,
                                maxWidth: double.infinity,
                                maxHeight: double.infinity,
                                child: Transform(
                                  transform: Matrix4.identity()
                                    ..translateByDouble(dx, dy, 0, 1)
                                    ..scaleByDouble(scale, scale, 1, 1),
                                  child: SizedBox(
                                    width: math.max(contentW, bounds.right),
                                    height: math.max(contentH, bounds.bottom),
                                    child: RepaintBoundary(
                                      child: Stack(
                                        children: [
                                          for (final shape in _shapes)
                                            _buildShapeLayer(shape),
                                          Positioned.fill(
                                            child: IgnorePointer(
                                              child: RepaintBoundary(
                                                child: CustomPaint(
                                                  painter:
                                                      OutlineOverlayPainter(
                                                    shapes: _shapes,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned.fill(
                                            child: IgnorePointer(
                                              child: RepaintBoundary(
                                                child: CustomPaint(
                                                  painter:
                                                      SelectionHighlightPainter(
                                                    selectedPathGetter: () =>
                                                        _selectedShape
                                                            ?.parsedPath,
                                                    repaint: _selectionVersion,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          ),
        ),
        if (_panMode)
          Positioned(
            top: 8,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
                  decoration: BoxDecoration(
                    color: AppColors.textHighEmphasisLight.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.black.withValues(alpha: 0.16),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.pan_tool_rounded,
                        size: 14,
                        color: AppColors.white,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Pan mode',
                        style: TextStyle(
                          fontFamily: 'Fredoka',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Semantics(
                        button: true,
                        label: 'Switch to Draw',
                        excludeSemantics: true,
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() => _panMode = false);
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Text(
                                    'Draw',
                                    style: TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onPrimaryLight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _handleCanvasPointerEnd() {
    _activePointers = (_activePointers - 1).clamp(0, 999);
    if (_activePointers == 0) {
      final sid = _currentActiveShapeId;
      final stroke = _currentActiveStroke;
      if (sid != null && stroke != null) {
        _commitStroke(sid, stroke);
        _strokeNotifiers[sid]?.value++;
        _updateContentAfterStroke(stroke);
      }
      _currentActiveStroke = null;
      _currentActiveShapeId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshHeader();
      });
    }
  }

  Widget _buildShapeLayer(SvgShape shape) {
    final shapeNotifier = _strokeNotifiers.putIfAbsent(
      shape.id,
      () => ValueNotifier(0),
    );
    final fillNotifier = _fillNotifiers.putIfAbsent(
      shape.id,
      () => ValueNotifier(0),
    );

    return Stack(
      children: [
        CustomPaint(
          painter: FillPainter(
            path: shape.parsedPath,
            fillColorGetter: () => _fillColors[shape.id] ?? Colors.transparent,
            repaint: fillNotifier,
          ),
        ),
        PathHitRegion(
          path: shape.parsedPath,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (details) {
              if (_panMode || shape.isOutline || _activePointers > 0) return;

              if (_selectedTool == 'bucket_fill') {
                if (_pendingFillPointer != details.pointer) {
                  _clearPendingFill();
                  _pendingFillPointer = details.pointer;
                  _pendingFillOrigin = details.position;
                }
                _pendingFillShapes.add(shape);
                return;
              }

              if (_selectedShape?.id != shape.id) {
                _selectedShape = shape;
                _selectionVersion.value++;
              }
              _startStroke(shape.id, details.localPosition);
              _scheduleRepaint();
            },
            onPointerUp: (details) {
              if (_pendingFillPointer != details.pointer) return;
              final pending = List<SvgShape>.from(_pendingFillShapes);
              _clearPendingFill();
              if (_panMode) return;
              for (final filled in pending) {
                _applyBucketFill(filled);
              }
            },
            onPointerCancel: (details) {
              if (_pendingFillPointer == details.pointer) {
                _clearPendingFill();
              }
            },
            onPointerMove: (details) {
              if (_pendingFillPointer == details.pointer) {
                final origin = _pendingFillOrigin;
                if (origin != null &&
                    (details.position - origin).distance > kTouchSlop) {
                  _clearPendingFill();
                }
                return;
              }
              if (_panMode || _activePointers > 1) return;
              if (_selectedShape?.id == shape.id) {
                _appendStrokePoint(shape.id, details.localPosition);
                _scheduleRepaint();
              }
            },
            child: RepaintBoundary(
              child: CustomPaint(
                painter: CachedStrokePainter(
                  cachedPictures: _cachedPictures,
                  cachedImages: _cachedImages,
                  shapeId: shape.id,
                  clipPath: shape.parsedPath,
                  imageOrigin: _rasterRects[shape.id]?.topLeft ?? Offset.zero,
                  cachedImageScales: _cachedImageScales,
                  shapeRect: _rasterRects[shape.id],
                  baseLayerGetter: () => _baseStrokeLayer,
                  baseLayerScaleGetter: () => _baseLayerScale,
                  isBaseVisibleGetter: () => _isBaseVisible(shape),
                  activeShapeIdGetter: () => _currentActiveShapeId,
                  activeStrokeGetter: () => _currentActiveStroke,
                  useSaveLayer: true,
                  repaint: shapeNotifier,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StudioIconSurface extends StatelessWidget {
  final Widget child;

  const _StudioIconSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceContainer : AppColors.dockSurface,
        shape: BoxShape.circle,
        border: Border.all(color: ext.hairlineBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StudioDotGridPainter extends CustomPainter {
  final Color dotColor;

  const _StudioDotGridPainter({
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double spacing = 22.0;
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    for (double y = spacing / 2; y < size.height; y += spacing) {
      for (double x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StudioDotGridPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor;
}

class _SavingArtworkOverlay extends StatefulWidget {
  final String title;
  final Widget artworkPreview;

  const _SavingArtworkOverlay({
    required this.title,
    required this.artworkPreview,
  });

  @override
  State<_SavingArtworkOverlay> createState() => _SavingArtworkOverlayState();
}

class _SavingArtworkOverlayState extends State<_SavingArtworkOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  double _dotScale(double phaseShift) {
    final t = (_pulseController.value + phaseShift) % 1.0;
    final wave = (0.5 - (t - 0.5).abs()) * 2.0;
    return 0.78 + 0.37 * wave;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface =
        isDark ? AppColors.darkBackground : AppColors.backgroundLight;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final hairline =
        isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Saving ${widget.title}',
      child: Material(
        color: surface,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: surface.withValues(alpha: 0.94),
                  border: Border(bottom: BorderSide(color: hairline)),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 40),
                    Expanded(
                      child: Text(
                        'Save artwork',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 248,
                          height: 248,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: cardSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: hairline),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.black.withValues(alpha: 0.08),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                AnimatedBuilder(
                                  animation: _pulseController,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: widget.artworkPreview,
                                  ),
                                  builder: (context, child) {
                                    final scale = disableAnimations
                                        ? 1.0
                                        : 1.0 + 0.04 * _pulseController.value;
                                    return Transform.scale(
                                      scale: scale,
                                      child: child,
                                    );
                                  },
                                ),
                                BackdropFilter(
                                  filter: ui.ImageFilter.blur(
                                    sigmaX: 3.5,
                                    sigmaY: 3.5,
                                  ),
                                  child: Container(
                                    color: surface.withValues(alpha: 0.72),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 60,
                                          height: 60,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              SizedBox(
                                                width: 60,
                                                height: 60,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 3,
                                                  color: scheme.primary,
                                                ),
                                              ),
                                              Icon(
                                                Icons.brush_rounded,
                                                size: 24,
                                                color: scheme.primary,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: cardSurface,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(color: hairline),
                                          ),
                                          child: Text(
                                            'Flattening layers',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                              color: scheme.onSurface,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        AnimatedBuilder(
                                          animation: _pulseController,
                                          builder: (context, _) => Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _PaletteDot(
                                                AppColors.primary,
                                                scale: disableAnimations
                                                    ? 1.0
                                                    : _dotScale(0.0),
                                              ),
                                              const SizedBox(width: 5),
                                              _PaletteDot(
                                                AppColors.secondary,
                                                scale: disableAnimations
                                                    ? 1.0
                                                    : _dotScale(0.25),
                                              ),
                                              const SizedBox(width: 5),
                                              _PaletteDot(
                                                AppColors.tertiary,
                                                scale: disableAnimations
                                                    ? 1.0
                                                    : _dotScale(0.5),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Column(
                            children: [
                              Text(
                                'Saving ${widget.title}',
                                textAlign: TextAlign.center,
                                style:
                                    Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Preserving pigment texture and crisp ink outlines at high resolution.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 16),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  minHeight: 6,
                                  backgroundColor: isDark
                                      ? AppColors.darkSurfaceContainerHigh
                                      : AppColors.surfaceContainer,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteDot extends StatelessWidget {
  final Color color;
  final double scale;

  const _PaletteDot(this.color, {this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
