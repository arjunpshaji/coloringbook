import 'dart:math' as math;

import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Curated harmonious pigment pack modeled after mindful coloring apps (Lake,
/// Pigment, Zen Color) so artists can color with cohesive palettes immediately.
class CuratedPigmentPalette {
  final String name;
  final List<Color> colors;

  const CuratedPigmentPalette({
    required this.name,
    required this.colors,
  });
}

/// Dock / rails containing the 6 coloring tools, brush size shortcut,
/// curated artist pigment packs, and dynamic 8-tint shade bar.
///
/// Adapts smoothly to both Light Warm Linen and Dark Zen Charcoal modes while
/// keeping a studio bottom dock in portrait and side rails in landscape.
class DrawingToolsAndPaletteWidget extends StatefulWidget {
  final String selectedTool;
  final Color selectedColor;
  final ValueChanged<String> onToolSelected;
  final ValueChanged<Color> onColorSelected;
  final VoidCallback onWidthAdjustment;
  final bool isDesktop;
  final double? brushWidth;

  const DrawingToolsAndPaletteWidget({
    super.key,
    required this.selectedTool,
    required this.selectedColor,
    required this.onToolSelected,
    required this.onColorSelected,
    required this.onWidthAdjustment,
    this.isDesktop = false,
    this.brushWidth,
  });

  static const List<({String name, String label, String icon})> tools = [
    (name: 'eraser', label: 'Eraser', icon: AppAssets.eraserIcon),
    (name: 'bucket_fill', label: 'Fill', icon: AppAssets.paintTubeIcon),
    (name: 'pencil', label: 'Pencil', icon: AppAssets.pencilIcon),
    (name: 'brush', label: 'Brush', icon: AppAssets.brushIcon),
    (name: 'glitter', label: 'Glitter', icon: AppAssets.glitterIcon),
    (name: 'marker', label: 'Marker', icon: AppAssets.markerIcon),
  ];

  static List<Color> generateShades(Color base) {
    return List.generate(
      8,
      (i) => Color.lerp(base, Colors.white, (i + 1) / 12.0)!,
    );
  }

  static const List<CuratedPigmentPalette> curatedPalettes = [
    CuratedPigmentPalette(
      name: 'Studio Mix',
      colors: [
        Color(0xFF2D6373), // Mineral Teal (default)
        Color(0xFFA8334C), // Venetian Crimson
        Color(0xFF4A7856), // Garden Sage
        Color(0xFFD49A3A), // Warm Ochre
        Color(0xFF7B4B75), // Dusty Plum
        Color(0xFFC76D45), // Burnt Terracotta
        Color(0xFFD16D82), // Rosehip Petal
        Color(0xFF6B4E3D), // Espresso Bark
        Color(0xFF4E8995), // Aegean Surf
        Color(0xFF465C7A), // Deep Fjord
        Color(0xFF7D8C56), // Olive Branch
        Color(0xFF9C727E), // Mauve Chalk
        Color(0xFFB5A999), // Sandstone
        Color(0xFF26272B), // Charcoal Ink
      ],
    ),
    CuratedPigmentPalette(
      name: 'Botanical',
      colors: [
        Color(0xFF2E5C4E),
        Color(0xFF567D63),
        Color(0xFF8AA88E),
        Color(0xFFC2CEB5),
        Color(0xFFA66B4F),
        Color(0xFFC79B74),
        Color(0xFF8C6B62),
        Color(0xFFB58C94),
        Color(0xFF5E534A),
      ],
    ),
    CuratedPigmentPalette(
      name: 'Pastel',
      colors: [
        Color(0xFFE3A6B2),
        Color(0xFFF0C7A8),
        Color(0xFFEBD99E),
        Color(0xFFB3D1BA),
        Color(0xFFA8C7CF),
        Color(0xFFB9BED9),
        Color(0xFFCBBAD6),
        Color(0xFFE5DFD5),
      ],
    ),
    CuratedPigmentPalette(
      name: 'Terracotta',
      colors: [
        Color(0xFF9E472A),
        Color(0xFFC46B43),
        Color(0xFFD9955B),
        Color(0xFFE3C088),
        Color(0xFF8A3846),
        Color(0xFF5D6E59),
        Color(0xFF7A6855),
        Color(0xFF3E302B),
      ],
    ),
    CuratedPigmentPalette(
      name: 'Nordic',
      colors: [
        Color(0xFF384E63),
        Color(0xFF5C768D),
        Color(0xFF8BA4B8),
        Color(0xFF54736E),
        Color(0xFF91A8A3),
        Color(0xFFB5A292),
        Color(0xFFD4CBBF),
        Color(0xFF2A2D34),
      ],
    ),
  ];

  static List<Color> get baseColors => curatedPalettes.first.colors;

  static const Map<int, String> _baseColorNames = {
    0xFF2D6373: 'Mineral Teal',
    0xFFA8334C: 'Venetian Crimson',
    0xFF4A7856: 'Garden Sage',
    0xFFD49A3A: 'Warm Ochre',
    0xFF7B4B75: 'Dusty Plum',
    0xFFC76D45: 'Burnt Terracotta',
    0xFFD16D82: 'Rosehip Petal',
    0xFF6B4E3D: 'Espresso Bark',
    0xFF4E8995: 'Aegean Surf',
    0xFF465C7A: 'Deep Fjord',
    0xFF7D8C56: 'Olive Branch',
    0xFF9C727E: 'Mauve Chalk',
    0xFFB5A999: 'Sandstone',
    0xFF26272B: 'Charcoal Ink',
    0xFF2E5C4E: 'Deep Eucalyptus',
    0xFF567D63: 'Forest Moss',
    0xFF8AA88E: 'Sage Wash',
    0xFFC2CEB5: 'Lichen Pale',
    0xFFA66B4F: 'Clay Sienna',
    0xFFC79B74: 'Raw Linen',
    0xFF8C6B62: 'Mushroom Taupe',
    0xFFB58C94: 'Pressed Rose',
    0xFF5E534A: 'Umber Soil',
    0xFFE3A6B2: 'Blush Petal',
    0xFFF0C7A8: 'Peach Nectar',
    0xFFEBD99E: 'Buttercream',
    0xFFB3D1BA: 'Mint Dew',
    0xFFA8C7CF: 'Seafoam Glass',
    0xFFB9BED9: 'Periwinkle Mist',
    0xFFCBBAD6: 'Lavender Fog',
    0xFFE5DFD5: 'Warm Pearl',
    0xFF9E472A: 'Sunlit Clay',
    0xFFC46B43: 'Spiced Terracotta',
    0xFFD9955B: 'Cinnamon Amber',
    0xFFE3C088: 'Honey Sand',
    0xFF8A3846: 'Mulberry Wine',
    0xFF5D6E59: 'Olive Leaf',
    0xFF7A6855: 'Driftwood',
    0xFF3E302B: 'Cocoa Ink',
    0xFF384E63: 'Fjord Deep',
    0xFF5C768D: 'Nordic Slate',
    0xFF8BA4B8: 'Glacier Mist',
    0xFF54736E: 'Spruce Green',
    0xFF91A8A3: 'Sea Mist',
    0xFFB5A292: 'Warm Birch',
    0xFFD4CBBF: 'Stone Cream',
    0xFF2A2D34: 'Slate Charcoal',
    0xFF1E88E5: 'Cobalt Blue',
    0xFFE53935: 'Red',
    0xFF000000: 'Black',
    0xFFFFFFFF: 'White',
  };

  /// Returns a human-readable color name for accessibility announcements.
  static String colorNameFor(Color color) {
    final named = _baseColorNames[color.toARGB32()];
    if (named != null) return named;
    return 'Custom pigment';
  }

  @override
  State<DrawingToolsAndPaletteWidget> createState() =>
      _DrawingToolsAndPaletteWidgetState();
}

class _DrawingToolsAndPaletteWidgetState
    extends State<DrawingToolsAndPaletteWidget> {
  final GlobalKey<TooltipState> _helpTooltipKey = GlobalKey<TooltipState>();
  int _activePaletteIndex = 0;
  late Color _selectedBaseColor;
  late Color _selectedShadeColor;
  late Color _lastNonEraserColor;
  late List<Color> _shades;

  @override
  void initState() {
    super.initState();
    _selectedBaseColor = widget.selectedColor;
    _selectedShadeColor = widget.selectedColor;
    _lastNonEraserColor = widget.selectedColor != const Color(0xFFFFFFFF)
        ? widget.selectedColor
        : DrawingToolsAndPaletteWidget.baseColors.first;
    _shades = DrawingToolsAndPaletteWidget.generateShades(_selectedBaseColor);
  }

  @override
  void didUpdateWidget(covariant DrawingToolsAndPaletteWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedColor != oldWidget.selectedColor &&
        widget.selectedColor != _selectedShadeColor) {
      _selectedBaseColor = widget.selectedColor;
      _selectedShadeColor = widget.selectedColor;
      if (widget.selectedColor != const Color(0xFFFFFFFF)) {
        _lastNonEraserColor = widget.selectedColor;
      }
      _shades = DrawingToolsAndPaletteWidget.generateShades(_selectedBaseColor);
    }
  }

  void _selectBaseColor(Color base) {
    setState(() {
      _selectedBaseColor = base;
      _selectedShadeColor = base;
      if (base != const Color(0xFFFFFFFF)) {
        _lastNonEraserColor = base;
      }
      _shades = DrawingToolsAndPaletteWidget.generateShades(base);
    });
    widget.onColorSelected(base);
  }

  void _selectShade(Color shade) {
    setState(() {
      _selectedShadeColor = shade;
      if (shade != const Color(0xFFFFFFFF)) {
        _lastNonEraserColor = shade;
      }
    });
    widget.onColorSelected(shade);
  }

  void _selectPalettePack(int index) {
    if (_activePaletteIndex == index) return;
    HapticFeedback.selectionClick();
    final pack = DrawingToolsAndPaletteWidget.curatedPalettes[index];
    setState(() {
      _activePaletteIndex = index;
    });
    if (!pack.colors.contains(_selectedBaseColor) && pack.colors.isNotEmpty) {
      _selectBaseColor(pack.colors.first);
      if (widget.selectedTool == 'eraser') {
        widget.onToolSelected('brush');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dockSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.dockSurface;
    final isEraser = widget.selectedTool == 'eraser';
    final isFill = widget.selectedTool == 'bucket_fill';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
      decoration: BoxDecoration(
        color: dockSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ext.hairlineBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.28 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDockHeader(
            context,
            isEraser: isEraser,
            isFill: isFill,
            scheme: scheme,
            ext: ext,
          ),
          const SizedBox(height: 6),
          _buildToolRow(context, dockSurface, scheme, ext),
          const SizedBox(height: 8),
          _buildShadesSlot(isEraser: isEraser, scheme: scheme, ext: ext),
          const SizedBox(height: 4),
          _buildPalettePackChips(scheme, ext),
          _buildPaletteRow(),
        ],
      ),
    );
  }

  Widget _buildDockHeader(
    BuildContext context, {
    required bool isEraser,
    required bool isFill,
    required ColorScheme scheme,
    required DabbleThemeExtension ext,
  }) {
    final activeColor = isEraser ? AppColors.white : _selectedShadeColor;
    final activeName = isEraser
        ? 'Eraser'
        : DrawingToolsAndPaletteWidget.colorNameFor(_selectedBaseColor);
    final helpMessage = kIsWeb || widget.isDesktop
        ? 'Double-tap a brush or use Size to adjust width'
        : 'Long-press a brush or tap Size to adjust width';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          _ColorWellPreview(
            color: activeColor,
            colorLabel: activeName,
            isEraser: isEraser,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isEraser
                  ? 'Tap or drag to erase strokes'
                  : isFill
                      ? 'Tap any region to fill'
                      : 'Drag on canvas to color',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (!isFill) ...[
            const SizedBox(width: 8),
            _BrushSizePill(
              width: widget.brushWidth,
              color: activeColor,
              isEraser: isEraser,
              onTap: widget.onWidthAdjustment,
            ),
          ],
          const SizedBox(width: 4),
          Tooltip(
            key: _helpTooltipKey,
            preferBelow: false,
            waitDuration: const Duration(milliseconds: 200),
            showDuration: const Duration(seconds: 5),
            message: helpMessage,
            enableFeedback: true,
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            child: IconButton(
              tooltip: 'Brush size help',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              onPressed: () {
                HapticFeedback.selectionClick();
                _helpTooltipKey.currentState?.ensureTooltipVisible();
              },
              icon: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: ext.cardWellSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: ext.hairlineBorder),
                ),
                child: Icon(
                  Icons.question_mark_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolRow(
    BuildContext context,
    Color dockSurface,
    ColorScheme scheme,
    DabbleThemeExtension ext,
  ) {
    return SizedBox(
      height: 74,
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: DrawingToolsAndPaletteWidget.tools.map((tool) {
              final isSelected = widget.selectedTool == tool.name;
              final activeAccent = _resolveToolAccent(
                _selectedShadeColor,
                scheme,
                dockSurface,
              );

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: tool.label,
                  excludeSemantics: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        widget.onToolSelected(tool.name);
                        if (tool.name == 'eraser') {
                          _selectBaseColor(const Color(0xFFFFFFFF));
                        } else if (_selectedBaseColor ==
                            const Color(0xFFFFFFFF)) {
                          _selectBaseColor(_lastNonEraserColor);
                        }
                      },
                      onLongPress: widget.isDesktop
                          ? null
                          : () {
                              if (isSelected && tool.name != 'bucket_fill') {
                                widget.onWidthAdjustment();
                              }
                            },
                      onDoubleTap: widget.isDesktop
                          ? () {
                              if (isSelected && tool.name != 'bucket_fill') {
                                widget.onWidthAdjustment();
                              }
                            }
                          : null,
                      child: AnimatedContainer(
                        duration: DabbleMotion.stateChangeDuration,
                        curve: DabbleMotion.stateChangeCurve,
                        constraints:
                            const BoxConstraints(minWidth: 58, minHeight: 70),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? scheme.primaryContainer.withValues(alpha: 0.72)
                              : ext.cardWellSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? scheme.primary
                                : ext.hairlineBorder,
                            width: isSelected ? 1.8 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 28,
                              height: 28,
                              child: Center(
                                child: _ToolIconGlyph(
                                  toolName: tool.name,
                                  isSelected: isSelected,
                                  accentColor: activeAccent,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tool.label,
                              style: TextStyle(
                                fontFamily: 'Fredoka',
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? scheme.primary
                                    : scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            AnimatedContainer(
                              duration: DabbleMotion.stateChangeDuration,
                              curve: DabbleMotion.stateChangeCurve,
                              width: isSelected ? 18 : 0,
                              height: 3,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildShadesSlot({
    required bool isEraser,
    required ColorScheme scheme,
    required DabbleThemeExtension ext,
  }) {
    final baseName =
        DrawingToolsAndPaletteWidget.colorNameFor(_selectedBaseColor);

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: ext.cardWellSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ext.hairlineBorder),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: isEraser
            ? Padding(
                key: const ValueKey('eraser-bar'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: _ToolIconGlyph(
                        toolName: 'eraser',
                        isSelected: true,
                        accentColor: scheme.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Pick any pigment below to resume painting',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                key: const ValueKey('shades-bar'),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_shades.length, (i) {
                    final shade = _shades[i];
                    final isSelected = _selectedShadeColor == shade;
                    return _SwatchWell(
                      color: shade,
                      semanticLabel: '$baseName tint ${i + 1}',
                      isSelected: isSelected,
                      size: 26,
                      selectedSize: 32,
                      tapSize: 48,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _selectShade(shade);
                      },
                    );
                  }),
                ),
              ),
      ),
    );
  }

  Widget _buildPalettePackChips(ColorScheme scheme, DabbleThemeExtension ext) {
    final packs = DrawingToolsAndPaletteWidget.curatedPalettes;
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: packs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final pack = packs[index];
          final active = _activePaletteIndex == index;
          return Semantics(
            button: true,
            selected: active,
            label: '${pack.name} pigment palette',
            excludeSemantics: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _selectPalettePack(index),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Center(
                    child: AnimatedContainer(
                      duration: DabbleMotion.stateChangeDuration,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? scheme.primaryContainer
                            : ext.cardWellSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: active ? scheme.primary : ext.hairlineBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ...pack.colors.take(3).map(
                                (dot) => Container(
                                  width: 7,
                                  height: 7,
                                  margin: const EdgeInsets.only(right: 3),
                                  decoration: BoxDecoration(
                                    color: dot,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          const SizedBox(width: 3),
                          Text(
                            pack.name,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaletteRow() {
    final activeColors = DrawingToolsAndPaletteWidget
        .curatedPalettes[_activePaletteIndex]
        .colors;
    return SizedBox(
      height: 50,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: activeColors.map((color) {
            final isSelected = _selectedBaseColor == color;
            return _SwatchWell(
              color: color,
              semanticLabel: DrawingToolsAndPaletteWidget.colorNameFor(color),
              isSelected: isSelected,
              size: 30,
              selectedSize: 36,
              tapSize: 48,
              onTap: () {
                HapticFeedback.lightImpact();
                _selectBaseColor(color);
                if (widget.selectedTool == 'eraser' &&
                    color != const Color(0xFFFFFFFF)) {
                  widget.onToolSelected('brush');
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Adaptive vertical tool rail for landscape screens.
class LandscapeToolRail extends StatefulWidget {
  final String selectedTool;
  final ValueChanged<String> onToolSelected;
  final VoidCallback onWidthAdjustment;
  final bool isDesktop;
  final Color? selectedColor;
  final double? brushWidth;

  const LandscapeToolRail({
    super.key,
    required this.selectedTool,
    required this.onToolSelected,
    required this.onWidthAdjustment,
    this.isDesktop = false,
    this.selectedColor,
    this.brushWidth,
  });

  @override
  State<LandscapeToolRail> createState() => _LandscapeToolRailState();
}

class _LandscapeToolRailState extends State<LandscapeToolRail> {
  final GlobalKey<TooltipState> _helpTooltipKey = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final railSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.dockSurface;
    final isFill = widget.selectedTool == 'bucket_fill';
    final helpMessage = kIsWeb || widget.isDesktop
        ? 'Double-tap a selected brush or tap Size to adjust width'
        : 'Long-press a selected brush or tap Size to adjust width';

    return Container(
      width: 90,
      margin: const EdgeInsets.fromLTRB(10, 6, 4, 10),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: railSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ext.hairlineBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          if (!isFill) ...[
            _BrushSizePill(
              width: widget.brushWidth,
              color: widget.selectedTool == 'eraser'
                  ? AppColors.white
                  : (widget.selectedColor ?? scheme.primary),
              isEraser: widget.selectedTool == 'eraser',
              compact: true,
              onTap: widget.onWidthAdjustment,
            ),
            const SizedBox(height: 6),
          ],
          Tooltip(
            key: _helpTooltipKey,
            message: helpMessage,
            child: IconButton(
              tooltip: 'Brush size help',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              onPressed: () {
                HapticFeedback.selectionClick();
                _helpTooltipKey.currentState?.ensureTooltipVisible();
              },
              icon: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: ext.cardWellSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: ext.hairlineBorder),
                ),
                child: Icon(
                  Icons.question_mark_rounded,
                  size: 14,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: DrawingToolsAndPaletteWidget.tools.map((tool) {
                  final isSelected = widget.selectedTool == tool.name;
                  final activeAccent = _resolveToolAccent(
                    widget.selectedColor ?? scheme.primary,
                    scheme,
                    railSurface,
                  );

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: tool.label,
                      excludeSemantics: true,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            if (!isSelected) {
                              widget.onToolSelected(tool.name);
                            }
                          },
                          onLongPress: widget.isDesktop
                              ? null
                              : () {
                                  if (isSelected &&
                                      tool.name != 'bucket_fill') {
                                    widget.onWidthAdjustment();
                                  }
                                },
                          onDoubleTap: widget.isDesktop
                              ? () {
                                  if (isSelected &&
                                      tool.name != 'bucket_fill') {
                                    widget.onWidthAdjustment();
                                  }
                                }
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            constraints: const BoxConstraints(
                              minWidth: 68,
                              minHeight: 54,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? scheme.primaryContainer
                                      .withValues(alpha: 0.72)
                                  : ext.cardWellSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? scheme.primary
                                    : ext.hairlineBorder,
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                _ToolIconGlyph(
                                  toolName: tool.name,
                                  isSelected: isSelected,
                                  accentColor: tool.name == 'eraser'
                                      ? scheme.primary
                                      : activeAccent,
                                  size: 22,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  tool.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Fredoka',
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? scheme.primary
                                        : scheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Adaptive vertical color + shade rail for landscape screens.
class LandscapeColorRail extends StatefulWidget {
  final String selectedTool;
  final Color selectedColor;
  final ValueChanged<Color> onColorSelected;
  final ValueChanged<String> onToolSelected;

  const LandscapeColorRail({
    super.key,
    required this.selectedTool,
    required this.selectedColor,
    required this.onColorSelected,
    required this.onToolSelected,
  });

  @override
  State<LandscapeColorRail> createState() => _LandscapeColorRailState();
}

class _LandscapeColorRailState extends State<LandscapeColorRail> {
  int _activePaletteIndex = 0;
  late Color _selectedBaseColor;
  late Color _selectedShadeColor;
  late List<Color> _shades;

  @override
  void initState() {
    super.initState();
    _selectedBaseColor = widget.selectedColor;
    _selectedShadeColor = widget.selectedColor;
    _shades = DrawingToolsAndPaletteWidget.generateShades(_selectedBaseColor);
  }

  @override
  void didUpdateWidget(covariant LandscapeColorRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedColor != oldWidget.selectedColor &&
        widget.selectedColor != _selectedShadeColor) {
      _selectedBaseColor = widget.selectedColor;
      _selectedShadeColor = widget.selectedColor;
      _shades =
          DrawingToolsAndPaletteWidget.generateShades(_selectedBaseColor);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final railSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.dockSurface;
    final shades = _shades;
    final baseName =
        DrawingToolsAndPaletteWidget.colorNameFor(_selectedBaseColor);
    final activeColors = DrawingToolsAndPaletteWidget
        .curatedPalettes[_activePaletteIndex]
        .colors;

    return Container(
      margin: const EdgeInsets.fromLTRB(4, 6, 10, 10),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: railSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ext.hairlineBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.selectedTool != 'eraser')
            Container(
              width: 50,
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: ext.cardWellSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ext.hairlineBorder),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: List.generate(shades.length, (i) {
                    final shade = shades[i];
                    final isSelected = _selectedShadeColor == shade;
                    return _SwatchWell(
                      color: shade,
                      semanticLabel: '$baseName tint ${i + 1}',
                      isSelected: isSelected,
                      size: 24,
                      selectedSize: 28,
                      tapSize: 48,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedShadeColor = shade);
                        widget.onColorSelected(shade);
                      },
                    );
                  }),
                ),
              ),
            ),
          SizedBox(
            width: 50,
            child: Column(
              children: [
                IconButton(
                  tooltip: 'Switch pigment palette',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _activePaletteIndex = (_activePaletteIndex + 1) %
                          DrawingToolsAndPaletteWidget.curatedPalettes.length;
                    });
                  },
                  icon: Icon(
                    Icons.palette_outlined,
                    size: 18,
                    color: scheme.primary,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      children: activeColors.map((color) {
                        final isSelected = _selectedBaseColor == color;
                        return _SwatchWell(
                          color: color,
                          semanticLabel:
                              DrawingToolsAndPaletteWidget.colorNameFor(color),
                          isSelected: isSelected,
                          size: 28,
                          selectedSize: 34,
                          tapSize: 48,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() {
                              _selectedBaseColor = color;
                              _selectedShadeColor = color;
                              _shades = DrawingToolsAndPaletteWidget
                                  .generateShades(color);
                            });
                            widget.onColorSelected(color);
                            if (widget.selectedTool == 'eraser' &&
                                color != const Color(0xFFFFFFFF)) {
                              widget.onToolSelected('brush');
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

Color _resolveToolAccent(
  Color brushColor,
  ColorScheme scheme,
  Color dockSurface,
) {
  final selectedBg = Color.alphaBlend(
    scheme.primaryContainer.withValues(alpha: 0.72),
    dockSurface,
  );
  if (_contrastRatio(brushColor, selectedBg) < 3.0) {
    return scheme.primary;
  }
  return brushColor;
}

class _ColorWellPreview extends StatelessWidget {
  final Color color;
  final String colorLabel;
  final bool isEraser;

  const _ColorWellPreview({
    required this.color,
    required this.colorLabel,
    required this.isEraser,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: isEraser ? 'Active tool: Eraser' : 'Selected pigment: $colorLabel',
      excludeSemantics: true,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: isEraser || color.computeLuminance() > 0.8
                ? scheme.outline
                : AppColors.white,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.14),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: isEraser
            ? const Icon(
                Icons.close_rounded,
                size: 13,
                color: AppColors.textMediumEmphasisLight,
              )
            : null,
      ),
    );
  }
}

class _BrushSizePill extends StatelessWidget {
  final double? width;
  final Color color;
  final bool isEraser;
  final bool compact;
  final VoidCallback onTap;

  const _BrushSizePill({
    required this.width,
    required this.color,
    required this.isEraser,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final displayWidth = (width ?? 16).round();
    final dotSize = ((width ?? 16) / 3.5).clamp(6.0, 14.0);

    return Semantics(
      button: true,
      label: 'Adjust stroke size, $displayWidth pixels',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10 : 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: ext.cardWellSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: ext.hairlineBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: dotSize,
                      height: dotSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isEraser ? AppColors.white : color,
                        border: isEraser || color.computeLuminance() > 0.85
                            ? Border.all(
                                color: scheme.outline,
                                width: 1,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      compact ? '$displayWidth' : '$displayWidth px',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwatchWell extends StatelessWidget {
  final Color color;
  final String semanticLabel;
  final bool isSelected;
  final double size;
  final double selectedSize;
  final double tapSize;
  final VoidCallback onTap;

  const _SwatchWell({
    required this.color,
    required this.semanticLabel,
    required this.isSelected,
    required this.size,
    required this.selectedSize,
    required this.tapSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ringColor =
        color.computeLuminance() > 0.72 ? scheme.primary : color;
    final checkColor = color.computeLuminance() > 0.45
        ? AppColors.textHighEmphasisLight
        : AppColors.white;

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: tapSize,
            height: tapSize,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: isSelected ? selectedSize : size,
                height: isSelected ? selectedSize : size,
                padding: EdgeInsets.all(isSelected ? 2.5 : 0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? AppColors.white : Colors.transparent,
                  border: isSelected
                      ? Border.all(color: ringColor, width: 2.5)
                      : null,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.16),
                      width: 0.75,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: (selectedSize * 0.48).clamp(11.0, 16.0),
                          color: checkColor,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolIconGlyph extends StatelessWidget {
  final String toolName;
  final bool isSelected;
  final Color accentColor;
  final double size;

  const _ToolIconGlyph({
    required this.toolName,
    required this.isSelected,
    required this.accentColor,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color =
        isSelected ? accentColor : scheme.onSurface.withValues(alpha: 0.85);

    if (toolName == 'eraser') {
      return CustomPaint(
        size: Size.square(size),
        painter: _EraserGlyphPainter(
          strokeColor: isSelected ? scheme.primary : scheme.onSurface,
          accentFill:
              isSelected ? scheme.primaryContainer : scheme.outlineVariant,
        ),
      );
    }

    final IconData iconData = switch (toolName) {
      'bucket_fill' => Icons.format_color_fill_rounded,
      'pencil' => Icons.edit_rounded,
      'brush' => Icons.brush_rounded,
      'glitter' => Icons.auto_awesome_rounded,
      'marker' => Icons.draw_rounded,
      _ => Icons.brush_rounded,
    };

    return Icon(iconData, size: size, color: color);
  }
}

class _EraserGlyphPainter extends CustomPainter {
  final Color strokeColor;
  final Color accentFill;

  const _EraserGlyphPainter({
    required this.strokeColor,
    required this.accentFill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s);

    canvas.save();
    canvas.translate(12.2, 11.4);
    canvas.rotate(-math.pi / 4);

    final bodyRect = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-8.0, -4.4, 8.0, 4.4),
      const Radius.circular(2.2),
    );
    final tipRect = RRect.fromRectAndCorners(
      const Rect.fromLTRB(-8.0, -4.4, -1.6, 4.4),
      topLeft: const Radius.circular(2.2),
      bottomLeft: const Radius.circular(2.2),
    );

    canvas.drawRRect(tipRect, Paint()..color = accentFill);

    final stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawRRect(bodyRect, stroke);
    canvas.drawLine(const Offset(-1.6, -4.4), const Offset(-1.6, 4.4), stroke);
    canvas.restore();

    canvas.drawLine(
      const Offset(9.0, 19.5),
      const Offset(20.0, 19.5),
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EraserGlyphPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.accentFill != accentFill;
}
