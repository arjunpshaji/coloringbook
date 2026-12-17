import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/app_theme.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:coloring_book_app/features/auth/data/local_auth_repository.dart';
import 'package:coloring_book_app/features/auth/presentation/sign_in_screen.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_template_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/models/svg_shape.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/svg_paint_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/canvas/widgets/drawing_tools_and_palette_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/creations/colored_images_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/gallery_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/gallery/widgets/tag_chip_widget.dart';
import 'package:coloring_book_app/features/coloring/presentation/home/home_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/settings/settings_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/shell/main_shell_screen.dart';
import 'package:coloring_book_app/features/coloring/presentation/widgets/coloring_snackbar.dart';
import 'package:coloring_book_app/features/onboarding/presentation/splash_screen.dart';
import 'package:coloring_book_app/features/onboarding/presentation/theme_picker_screen.dart';
import 'package:coloring_book_app/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryStorageRepository implements ArtworkStorageRepository {
  final List<SavedArtwork> _items = [];
  final Map<String, Map<String, dynamic>> _drawings = {};
  bool throwOnDelete = false;

  @override
  Future<void> deleteArtwork(String artworkId) async {
    if (throwOnDelete) {
      throw const FormatException('Corrupt index');
    }
    _items.removeWhere((e) => e.id == artworkId);
  }

  @override
  Future<SavedArtwork?> getLatestForTemplate(String templateId) async =>
      _items.where((e) => e.templateId == templateId).firstOrNull;

  @override
  Future<List<SavedArtwork>> listArtworks() async => List.of(_items);

  @override
  Future<Map<String, dynamic>?> loadDrawingJson(SavedArtwork artwork) async =>
      _drawings[artwork.id];

  @override
  Future<Uint8List?> loadPreviewBytes(SavedArtwork artwork) async => null;

  @override
  Future<Uint8List?> loadStrokeLayerBytes(SavedArtwork artwork) async => null;

  @override
  Future<SavedArtwork> saveArtwork({
    required ColoringTemplate template,
    String? existingArtworkId,
    required Map<String, dynamic> drawingJson,
    Uint8List? strokeLayerPngBytes,
    required Uint8List previewPngBytes,
  }) async {
    final saved = SavedArtwork(
      id: existingArtworkId ?? '${template.id}_1',
      templateId: template.id,
      title: template.title,
      svgSource: template.svgSource,
      isAssetSvg: template.isAssetSvg,
      fillsJsonPath: 'mem_fills',
      previewPngPath: 'mem_preview',
      updatedAt: DateTime.now(),
    );
    _drawings[saved.id] = drawingJson;
    _items.insert(0, saved);
    return saved;
  }
}

class _FakeExportService implements GalleryExportService {
  @override
  Future<bool> savePngToGallery({
    required Uint8List pngBytes,
    required String fileName,
  }) async =>
      true;
}

class _FakeShareService implements ShareService {
  @override
  Future<void> sharePng({
    required Uint8List pngBytes,
    required String fileName,
    String? text,
    Rect? sharePositionOrigin,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SVG Parsing (parseSvgIsolate)', () {
    test('parses comma-separated CSS class selectors and outline paths', () {
      const svg = '''
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
          <defs>
            <style>
              .st0, .st1 { stroke: #000; stroke-width: 1.5px; }
              .st0, .st1 { fill: #fff; }
            </style>
          </defs>
          <path id="region1" class="st0" d="M10,10 L90,10 L90,90 L10,90 Z"/>
          <path id="outline1" fill="#000000" d="M0,0 L10,0 L10,10 Z"/>
        </svg>
      ''';

      final shapes = parseSvgIsolate(svg);
      expect(shapes.length, 2);
      expect(shapes[0].id, 'region1');
      expect(shapes[0].isOutline, isFalse);
      expect(shapes[0].baseColorValue, 0xFFFFFFFF);
      expect(shapes[0].strokeColorValue, 0xFF000000);
      expect(shapes[0].strokeWidth, 1.5);

      expect(shapes[1].id, 'outline1');
      expect(shapes[1].isOutline, isTrue);
      expect(shapes[1].baseColorValue, 0xFF000000);
    });

    test('parses bundled penguin.svg regions cleanly', () async {
      final svgSource =
          await rootBundle.loadString('assets/coloring_pages/penguin.svg');
      final shapes = parseSvgIsolate(svgSource);
      expect(shapes, isNotEmpty);
      expect(shapes.any((s) => !s.isOutline), isTrue);
    });
  });

  group('DrawingToolsAndPaletteWidget', () {
    testWidgets('renders 6 tools without Pattern and keeps Glitter active',
        (tester) async {
      String selectedTool = 'bucket_fill';
      Color selectedColor = const Color(0xFF1E88E5);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => DrawingToolsAndPaletteWidget(
                selectedTool: selectedTool,
                selectedColor: selectedColor,
                onToolSelected: (t) => setState(() => selectedTool = t),
                onColorSelected: (c) => setState(() => selectedColor = c),
                onWidthAdjustment: () {},
              ),
            ),
          ),
        ),
      );

      for (final label in [
        'Eraser',
        'Fill',
        'Pencil',
        'Brush',
        'Glitter',
        'Marker',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Pattern'), findsNothing);

      await tester.tap(find.text('Glitter'));
      await tester.pumpAndSettle();
      expect(selectedTool, 'glitter');

      await tester.tap(find.text('Eraser'));
      await tester.pumpAndSettle();
      expect(selectedTool, 'eraser');
      expect(selectedColor, const Color(0xFFFFFFFF));

      await tester.tap(find.text('Pencil'));
      await tester.pumpAndSettle();
      expect(selectedTool, 'pencil');
      expect(selectedColor, const Color(0xFF1E88E5));

      // Switch curated pigment pack and verify swatch updates cleanly.
      expect(find.text('Studio Mix'), findsOneWidget);
      await tester.tap(find.text('Botanical'));
      await tester.pumpAndSettle();
      expect(
        selectedColor,
        DrawingToolsAndPaletteWidget.curatedPalettes[1].colors.first,
      );
    });

    testWidgets('canvas dock meets WCAG & tap guidelines in Nordic Slate dark mode',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.themeFor(
              StudioColorTheme.nordicSlate,
              Brightness.dark,
            ),
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: DrawingToolsAndPaletteWidget(
                  selectedTool: 'brush',
                  selectedColor:
                      DrawingToolsAndPaletteWidget.baseColors.first,
                  onToolSelected: (_) {},
                  onColorSelected: (_) {},
                  onWidthAdjustment: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    });
  });

  group('Gallery & Canvas Flow', () {
    testWidgets('loads bundled templates and filters by tag', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            templateRepositoryProvider.overrideWithValue(
              LocalTemplateRepository(),
            ),
            storageRepositoryProvider.overrideWithValue(
              _MemoryStorageRepository(),
            ),
            exportServiceProvider.overrideWithValue(_FakeExportService()),
            shareServiceProvider.overrideWithValue(_FakeShareService()),
          ],
          child: const MaterialApp(home: GalleryScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Playful Penguin'), findsOneWidget);
      expect(find.text('Rocket Adventure'), findsOneWidget);

      await tester.tap(find.widgetWithText(TagChipWidget, 'Space'));
      await tester.pumpAndSettle();

      expect(find.text('Rocket Adventure'), findsOneWidget);
      expect(find.text('Playful Penguin'), findsNothing);
    });

    testWidgets('opens SvgPaintScreen, fills region, and enables undo/save',
        (tester) async {
      SvgPaintScreen.debugSvgFetcher = (_) async => '''
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
          <path id="square" fill="#FFFFFF" stroke="#000000" stroke-width="2" d="M10,10 L190,10 L190,190 L10,190 Z"/>
        </svg>
      ''';
      addTearDown(() => SvgPaintScreen.debugSvgFetcher = null);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageRepositoryProvider.overrideWithValue(
              _MemoryStorageRepository(),
            ),
            exportServiceProvider.overrideWithValue(_FakeExportService()),
            shareServiceProvider.overrideWithValue(_FakeShareService()),
          ],
          child: const MaterialApp(
            home: SvgPaintScreen(
              template: ColoringTemplate(
                id: 'test_square',
                title: 'Test Square',
                svgSource: 'test.svg',
              ),
            ),
          ),
        ),
      );

      // Allow post-frame async isolate SVG parsing to complete deterministically.
      await tester.pump();
      for (int i = 0; i < 40; i++) {
        if (find.text('Loading illustration...').evaluate().isEmpty) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }

      expect(find.text('Loading illustration...'), findsNothing);
      expect(find.byTooltip('Undo'), findsOneWidget);
      expect(find.byTooltip('Save'), findsOneWidget);

      IconButton findIconByTooltip(String tooltip) {
        final tooltipFinder = find.byTooltip(tooltip);
        final ancestor = find.ancestor(
          of: tooltipFinder,
          matching: find.byType(IconButton),
        );
        if (ancestor.evaluate().isNotEmpty) {
          return tester.widget<IconButton>(ancestor.first);
        }
        return tester.widget<IconButton>(
          find.descendant(
            of: tooltipFinder,
            matching: find.byType(IconButton),
          ).first,
        );
      }

      // Save & Undo should be disabled before any edit.
      expect(findIconByTooltip('Undo').onPressed, isNull);
      expect(findIconByTooltip('Save').onPressed, isNull);

      // Tap the center of the InteractiveViewer canvas to bucket-fill the square.
      final viewerCenter = tester.getCenter(find.byType(InteractiveViewer));
      await tester.tapAt(viewerCenter);
      await tester.pump();

      expect(findIconByTooltip('Undo').onPressed, isNotNull);
      expect(findIconByTooltip('Save').onPressed, isNotNull);

      // Undo restores clean state.
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(findIconByTooltip('Undo').onPressed, isNull);
    });

    testWidgets('ColoredImagesScreen shows error message when delete throws', (
      WidgetTester tester,
    ) async {
      final repo = _MemoryStorageRepository()..throwOnDelete = true;
      await repo.saveArtwork(
        template: const ColoringTemplate(
          id: 'penguin',
          title: 'Penguin Creation',
          svgSource: 'assets/coloring_pages/penguin.svg',
        ),
        drawingJson: {'fillColors': {}},
        previewPngBytes: Uint8List.fromList([
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
        ]),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageRepositoryProvider.overrideWithValue(repo),
            exportServiceProvider.overrideWithValue(_FakeExportService()),
            shareServiceProvider.overrideWithValue(_FakeShareService()),
          ],
          child: const MaterialApp(home: ColoredImagesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Penguin Creation'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Delete Creation?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Could not delete this creation.'), findsOneWidget);
      expect(find.text('Penguin Creation'), findsOneWidget);
    });

    testWidgets('allows saving after removing the last saved fill on existing artwork',
        (tester) async {
      SvgPaintScreen.debugSvgFetcher = (_) async => '''
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
          <path id="square" fill="#FFFFFF" stroke="#000000" stroke-width="2" d="M10,10 L190,10 L190,190 L10,190 Z"/>
        </svg>
      ''';
      addTearDown(() => SvgPaintScreen.debugSvgFetcher = null);

      final repo = _MemoryStorageRepository();
      final saved = await repo.saveArtwork(
        template: const ColoringTemplate(
          id: 'test_square',
          title: 'Test Square',
          svgSource: 'test.svg',
        ),
        drawingJson: {
          'strokes': <String, dynamic>{},
          'fillColors': {'square': 0xFFE53935},
        },
        previewPngBytes: Uint8List.fromList([1]),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageRepositoryProvider.overrideWithValue(repo),
            exportServiceProvider.overrideWithValue(_FakeExportService()),
            shareServiceProvider.overrideWithValue(_FakeShareService()),
          ],
          child: MaterialApp(
            home: SvgPaintScreen(
              template: const ColoringTemplate(
                id: 'test_square',
                title: 'Test Square',
                svgSource: 'test.svg',
              ),
              existingArtwork: saved,
            ),
          ),
        ),
      );

      await tester.pump();
      for (int i = 0; i < 40; i++) {
        if (find.text('Loading illustration...').evaluate().isEmpty) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }
      await tester.pump();

      IconButton findIconByTooltip(String tooltip) {
        final tooltipFinder = find.byTooltip(tooltip);
        final ancestor = find.ancestor(
          of: tooltipFinder,
          matching: find.byType(IconButton),
        );
        if (ancestor.evaluate().isNotEmpty) {
          return tester.widget<IconButton>(ancestor.first);
        }
        return tester.widget<IconButton>(
          find.descendant(
            of: tooltipFinder,
            matching: find.byType(IconButton),
          ).first,
        );
      }

      expect(findIconByTooltip('Save').onPressed, isNull);

      // Select Eraser, then Fill, and tap the region to restore base white.
      await tester.tap(find.text('Eraser'));
      await tester.pump();
      await tester.tap(find.text('Fill'));
      await tester.pump();
      await tester.tapAt(tester.getCenter(find.byType(InteractiveViewer)));
      await tester.pump();

      expect(findIconByTooltip('Save').onPressed, isNotNull);
    });

    testWidgets('canvas and dock meet Flutter accessibility guidelines',
        (tester) async {
      final handle = tester.ensureSemantics();
      SvgPaintScreen.debugSvgFetcher = (_) async => '''
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
          <path id="square" fill="#FFFFFF" stroke="#000000" stroke-width="2" d="M10,10 L190,10 L190,190 L10,190 Z"/>
        </svg>
      ''';
      addTearDown(() => SvgPaintScreen.debugSvgFetcher = null);

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageRepositoryProvider.overrideWithValue(
                _MemoryStorageRepository(),
              ),
              exportServiceProvider.overrideWithValue(_FakeExportService()),
              shareServiceProvider.overrideWithValue(_FakeShareService()),
            ],
            child: const MaterialApp(
              home: SvgPaintScreen(
                template: ColoringTemplate(
                  id: 'a11y_square',
                  title: 'A11y Square',
                  svgSource: 'test.svg',
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        for (int i = 0; i < 40; i++) {
          if (find.text('Loading illustration...').evaluate().isEmpty) break;
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    });
  });

  group('Dabble Shell, Home & Settings', () {
    testWidgets('navigates across Home, Gallery, Creations, and Settings tabs',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final initialPrefs = await StudioPreferencesState.loadFromStorage();
      final container = ProviderContainer(
        overrides: [
          initialPreferencesStateProvider.overrideWithValue(initialPrefs),
          templateRepositoryProvider.overrideWithValue(
            LocalTemplateRepository(),
          ),
          storageRepositoryProvider.overrideWithValue(
            _MemoryStorageRepository(),
          ),
          exportServiceProvider.overrideWithValue(_FakeExportService()),
          shareServiceProvider.overrideWithValue(_FakeShareService()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (_, ref, _) {
              final dark = ref.watch(
                studioPreferencesProvider.select((s) => s.darkMode),
              );
              final palette = ref.watch(
                studioPreferencesProvider.select((s) => s.colorTheme),
              );
              return MaterialApp(
                theme: AppTheme.themeFor(palette, Brightness.light),
                darkTheme: AppTheme.themeFor(palette, Brightness.dark),
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                home: const MainShellScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ready to color today'), findsOneWidget);
      expect(find.text('Start coloring'), findsOneWidget);

      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Coloring gallery'), findsOneWidget);

      await tester.tap(find.text('Creations'));
      await tester.pumpAndSettle();
      expect(find.text('My creations'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Studio settings'), findsOneWidget);

      await tester.ensureVisible(find.text('Cold Press'));
      await tester.pumpAndSettle();
      expect(find.text('Paper grain'), findsOneWidget);

      await tester.tap(find.text('Cold Press'));
      await tester.pumpAndSettle();
      expect(
        container.read(studioPreferencesProvider).paperGrain,
        PaperGrain.coldPress,
      );
    });

    testWidgets('HomeScreen displays Resume page card when saved artwork exists',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _MemoryStorageRepository();
      await repo.saveArtwork(
        template: const ColoringTemplate(
          id: 'penguin',
          title: 'Playful Penguin',
          svgSource: 'assets/coloring_pages/penguin.svg',
        ),
        drawingJson: {'fillColors': {}},
        previewPngBytes: Uint8List.fromList([
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        ]),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            templateRepositoryProvider.overrideWithValue(
              LocalTemplateRepository(),
            ),
            storageRepositoryProvider.overrideWithValue(repo),
            exportServiceProvider.overrideWithValue(_FakeExportService()),
            shareServiceProvider.overrideWithValue(_FakeShareService()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your Studio'), findsOneWidget);
      expect(find.text('Resume page'), findsOneWidget);
      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('DAILY SPOTLIGHT'), findsOneWidget);
      expect(find.text('Fresh sheets'), findsOneWidget);
    });

    testWidgets(
        'HomeScreen Mood filter pills and See all CTA work inside MainShellScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialPreferencesStateProvider.overrideWithValue(
              const StudioPreferencesState(
                isLoaded: true,
                hasCompletedOnboarding: true,
              ),
            ),
            templateRepositoryProvider.overrideWithValue(
              LocalTemplateRepository(),
            ),
            storageRepositoryProvider.overrideWithValue(
              _MemoryStorageRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MainShellScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Filter Fresh sheets by tapping the Space mood pill.
      await tester.tap(find.text('Space').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Fresh sheets'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Rocket Adventure'), findsWidgets);
      expect(find.text('Sunny Sailboat'), findsNothing);

      // Restore All mood filter and verify non-Space sheet returns.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Fresh sheets'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sunny Sailboat'), findsOneWidget);

      // Tap See all to switch to Gallery tab.
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();

      expect(find.text('Coloring gallery'), findsOneWidget);
    });

    testWidgets('ColoringSnackbarCardWidget renders Dabble paper card styles',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Column(
              children: [
                ColoringSnackbarCardWidget(
                  message: 'Artwork saved!',
                  type: ColoringSnackbarType.success,
                ),
                ColoringSnackbarCardWidget(
                  message: 'Could not save artwork',
                  type: ColoringSnackbarType.error,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Artwork saved!'), findsOneWidget);
      expect(find.text('Could not save artwork'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });

    testWidgets(
        'Liquid Glass dock renders borderless active pill and handles rapid switching',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final initialPrefs = await StudioPreferencesState.loadFromStorage();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialPreferencesStateProvider.overrideWithValue(initialPrefs),
            templateRepositoryProvider.overrideWithValue(
              LocalTemplateRepository(),
            ),
            storageRepositoryProvider.overrideWithValue(
              _MemoryStorageRepository(),
            ),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              disableAnimations: false,
            ),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const MainShellScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Home + Liquid Glass overlays render multiple BackdropFilter surfaces.
      expect(find.byType(BackdropFilter), findsAtLeastNWidgets(2));
      expect(find.text('Ready to color today'), findsOneWidget);

      // Selected tab pill inside the dock has no crisp border outline.
      final decoratedBoxes = tester.widgetList<DecoratedBox>(
        find.byType(DecoratedBox),
      );
      final indicatorBox = decoratedBoxes.firstWhere(
        (box) =>
            box.decoration is BoxDecoration &&
            (box.decoration as BoxDecoration).gradient != null &&
            (box.decoration as BoxDecoration).borderRadius ==
                BorderRadius.circular(999),
      );
      expect((indicatorBox.decoration as BoxDecoration).border, isNull);

      await tester.tap(find.text('Settings'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Coloring gallery'), findsOneWidget);

      // Verify reduced-motion mode renders cleanly too.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialPreferencesStateProvider.overrideWithValue(initialPrefs),
            templateRepositoryProvider.overrideWithValue(
              LocalTemplateRepository(),
            ),
            storageRepositoryProvider.overrideWithValue(
              _MemoryStorageRepository(),
            ),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              disableAnimations: true,
            ),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const MainShellScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Creations'));
      await tester.pumpAndSettle();
      expect(find.text('My creations'), findsOneWidget);
    });
  });

  group('Onboarding, Auth & Whole-App Themes', () {
    test('StudioPreferencesNotifier persists colorTheme, darkMode, and onboarding',
        () async {
      SharedPreferences.setMockInitialValues({});
      final initial = await StudioPreferencesState.loadFromStorage();
      final container = ProviderContainer(
        overrides: [initialPreferencesStateProvider.overrideWithValue(initial)],
      );
      addTearDown(container.dispose);

      final state = container.read(studioPreferencesProvider);
      expect(state.isLoaded, isTrue);
      expect(state.colorTheme, StudioColorTheme.mulberryPress);
      expect(state.darkMode, isFalse);
      expect(state.hasCompletedOnboarding, isFalse);

      final notifier = container.read(studioPreferencesProvider.notifier);
      await notifier.setColorTheme(StudioColorTheme.studioJade);
      await notifier.setDarkMode(true);
      await notifier.completeOnboarding();

      final reloadedState = await StudioPreferencesState.loadFromStorage();
      expect(reloadedState.colorTheme, StudioColorTheme.studioJade);
      expect(reloadedState.darkMode, isTrue);
      expect(reloadedState.hasCompletedOnboarding, isTrue);

      // Legacy theme IDs remain backwards compatible.
      expect(StudioColorTheme.fromId('indigo_ink'), StudioColorTheme.nordicSlate);
      expect(
        StudioColorTheme.fromId('terracotta_sun'),
        StudioColorTheme.ochreUmber,
      );
    });

    testWidgets(
      'first-launch flows from Splash -> Guest -> ThemePicker -> MainShellScreen',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final initialPrefs = await StudioPreferencesState.loadFromStorage();
        final auth = LocalAuthRepository();
        final container = ProviderContainer(
          overrides: [
            initialPreferencesStateProvider.overrideWithValue(initialPrefs),
            authRepositoryProvider.overrideWithValue(auth),
            storageRepositoryProvider.overrideWithValue(
              _MemoryStorageRepository(),
            ),
          ],
        );
        addTearDown(() {
          container.dispose();
          auth.dispose();
        });

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const ColoringBookApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DabbleSplashScreen), findsOneWidget);
        expect(find.text('Get started'), findsOneWidget);
        expect(find.text('Continue as guest'), findsOneWidget);

        await tester.tap(find.text('Continue as guest'));
        await tester.pumpAndSettle();

        expect(auth.currentUser?.isGuest, isTrue);
        expect(find.byType(ThemePickerScreen), findsOneWidget);
        expect(find.text('Choose your studio look'), findsOneWidget);

        await tester.ensureVisible(find.text('Studio Charcoal'));
        await tester.tap(find.text('Studio Charcoal'));
        await tester.pumpAndSettle();
        expect(container.read(studioPreferencesProvider).darkMode, isTrue);

        await tester.ensureVisible(find.text('Zen Sage'));
        await tester.tap(find.text('Zen Sage'));
        await tester.pumpAndSettle();
        expect(
          container.read(studioPreferencesProvider).colorTheme,
          StudioColorTheme.studioJade,
        );

        await tester.tap(find.text('Apply theme & start coloring'));
        await tester.pumpAndSettle();

        expect(
          container.read(studioPreferencesProvider).hasCompletedOnboarding,
          isTrue,
        );
        expect(find.byType(MainShellScreen), findsOneWidget);
        expect(find.text('Ready to color today'), findsOneWidget);
      },
    );

    testWidgets(
      'SignInScreen validates inputs, supports email sign-up, and guest access',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final initialPrefs = await StudioPreferencesState.loadFromStorage();
        final auth = LocalAuthRepository();
        var authedCount = 0;
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialPreferencesStateProvider.overrideWithValue(initialPrefs),
              authRepositoryProvider.overrideWithValue(auth),
            ],
            child: MaterialApp(
              theme: AppTheme.themeFor(
                StudioColorTheme.mulberryPress,
                Brightness.light,
              ),
              home: SignInScreen(
                onAuthenticated: () => authedCount++,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger validation errors on empty submit.
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Sign in'),
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
        await tester.pumpAndSettle();
        expect(find.text('Enter a valid email address'), findsOneWidget);
        expect(
          find.text('Password must be at least 6 characters'),
          findsOneWidget,
        );
        expect(authedCount, 0);

        // Switch to Sign up and create an account.
        await tester.ensureVisible(find.text('Sign up'));
        await tester.tap(find.text('Sign up'));
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        expect(fields, findsNWidgets(3));
        await tester.enterText(fields.at(0), 'Maya Studio');
        await tester.enterText(fields.at(1), 'maya@dabble.studio');
        await tester.enterText(fields.at(2), 'palette123');
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Create account'),
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
        await tester.pumpAndSettle();

        expect(authedCount, 1);
        expect(auth.currentUser?.displayName, 'Maya Studio');
        expect(auth.currentUser?.email, 'maya@dabble.studio');
        expect(auth.currentUser?.isGuest, isFalse);
      },
    );

    testWidgets(
      'SettingsScreen updates account auth state and whole-app theme live',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'dabble_onboarding_complete': true,
        });
        final initialPrefs = await StudioPreferencesState.loadFromStorage();
        final auth = LocalAuthRepository();
        await auth.signInAsGuest();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialPreferencesStateProvider.overrideWithValue(initialPrefs),
              authRepositoryProvider.overrideWithValue(auth),
              templateRepositoryProvider.overrideWithValue(
                LocalTemplateRepository(),
              ),
              storageRepositoryProvider.overrideWithValue(
                _MemoryStorageRepository(),
              ),
            ],
            child: Consumer(
              builder: (_, ref, _) {
                final palette = ref.watch(
                  studioPreferencesProvider.select((s) => s.colorTheme),
                );
                final dark = ref.watch(
                  studioPreferencesProvider.select((s) => s.darkMode),
                );
                return MaterialApp(
                  theme: AppTheme.themeFor(palette, Brightness.light),
                  darkTheme: AppTheme.themeFor(palette, Brightness.dark),
                  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                  home: const SettingsScreen(),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Guest Artist'), findsOneWidget);
        expect(find.text('Sign in'), findsOneWidget);

        // Change color theme & dark mode live inside Settings.
        await tester.ensureVisible(find.text('Studio Charcoal'));
        await tester.tap(find.text('Studio Charcoal'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Graphite Mono'));
        await tester.tap(find.text('Graphite Mono'));
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(SettingsScreen));
        expect(Theme.of(ctx).brightness, Brightness.dark);
        expect(
          Theme.of(ctx).colorScheme.primary,
          StudioColorTheme.graphiteInk.darkPrimary,
        );

        // Open Sign In from Settings, authenticate, and verify Sign out appears.
        await tester.ensureVisible(find.text('Sign in'));
        await tester.tap(find.text('Sign in'));
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'arjun@dabble.studio');
        await tester.enterText(fields.at(1), 'colors123');
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Sign in'),
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
        await tester.pumpAndSettle();

        expect(find.text('arjun'), findsOneWidget);
        expect(find.text('Sign out'), findsOneWidget);

        await tester.ensureVisible(find.text('Sign out'));
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();

        expect(find.text('Sign in'), findsOneWidget);
      },
    );

    testWidgets(
      'returning user launch skips Splash and opens MainShellScreen directly',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'dabble_onboarding_complete': true,
          'dabble_color_theme': StudioColorTheme.ochreUmber.id,
          'dabble_dark_mode': true,
        });
        final initialPrefs = await StudioPreferencesState.loadFromStorage();
        final auth = LocalAuthRepository();
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialPreferencesStateProvider.overrideWithValue(initialPrefs),
              authRepositoryProvider.overrideWithValue(auth),
              storageRepositoryProvider.overrideWithValue(
                _MemoryStorageRepository(),
              ),
            ],
            child: const ColoringBookApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DabbleSplashScreen), findsNothing);
        expect(find.byType(MainShellScreen), findsOneWidget);

        final shellCtx = tester.element(find.byType(MainShellScreen));
        expect(Theme.of(shellCtx).brightness, Brightness.dark);
        expect(
          Theme.of(shellCtx).colorScheme.primary,
          StudioColorTheme.ochreUmber.darkPrimary,
        );
      },
    );

    testWidgets(
      'ThemePickerScreen meets WCAG text contrast in Studio Jade dark mode',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'dabble_color_theme': StudioColorTheme.studioJade.id,
          'dabble_dark_mode': true,
        });
        final jadePrefs = await StudioPreferencesState.loadFromStorage();

        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                initialPreferencesStateProvider.overrideWithValue(jadePrefs),
              ],
              child: MaterialApp(
                theme: AppTheme.themeFor(
                  StudioColorTheme.studioJade,
                  Brightness.dark,
                ),
                home: MediaQuery(
                  data: const MediaQueryData(size: Size(420, 900)),
                  child: Scaffold(
                    body: ColoredBox(
                      color: AppColors.darkBackground,
                      child: ThemePickerScreen(onComplete: () {}),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'HomeScreen meets WCAG text contrast in Sunset Rose dark mode',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'dabble_onboarding_complete': true,
          'dabble_color_theme': StudioColorTheme.sunsetRose.id,
          'dabble_dark_mode': true,
        });
        final rosePrefs = await StudioPreferencesState.loadFromStorage();

        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                initialPreferencesStateProvider.overrideWithValue(rosePrefs),
                templateRepositoryProvider.overrideWithValue(
                  LocalTemplateRepository(),
                ),
                storageRepositoryProvider.overrideWithValue(
                  _MemoryStorageRepository(),
                ),
              ],
              child: MaterialApp(
                theme: AppTheme.themeFor(
                  StudioColorTheme.sunsetRose,
                  Brightness.dark,
                ),
                home: const MediaQuery(
                  data: MediaQueryData(size: Size(420, 900)),
                  child: HomeScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      },
    );
  });
}
