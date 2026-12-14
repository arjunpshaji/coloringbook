import 'dart:math' as math;

import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Dock / rails containing the 7 coloring tools, brush size shortcut,
/// 21 base swatches, and dynamic 8-tint shade bar.
///
/// Uses an elevated studio bottom dock in portrait and floating studio side
/// rails in landscape so text, tooltips, and scrolling remain natural.
class DrawingToolsAndPaletteWidget extends StatefulWidget {
  final String selectedTool;
  final Color selectedColor;
  final ValueChanged<String> onToolSelected;
  final ValueChanged<Color> onColorSelected;
  final VoidCallback onWidthAdjustment;
  final bool isDesktop;
  final double? brushWidth;
  final int? selectedPatternIndex;

  const DrawingToolsAndPaletteWidget({
    super.key,
    required this.selectedTool,
    required this.selectedColor,
    required this.onToolSelected,
    required this.onColorSelected,
    required this.onWidthAdjustment,
    this.isDesktop = false,
    this.brushWidth,
    this.selectedPatternIndex,
  });

  static const List<({String name, String label, String icon})> tools = [
    (name: 'eraser', label: 'Eraser', icon: AppAssets.eraserIcon),
    (name: 'bucket_fill', label: 'Fill', icon: AppAssets.paintTubeIcon),
    (name: 'pencil', label: 'Pencil', icon: AppAssets.pencilIcon),
    (name: 'brush', label: 'Brush', icon: AppAssets.brushIcon),
    (name: 'glitter', label: 'Glitter', icon: AppAssets.glitterIcon),
    (name: 'pattern', label: 'Pattern', icon: AppAssets.patternIcon),
    (name: 'marker', label: 'Marker', icon: AppAssets.markerIcon),
  ];

  static List<Color> generateShades(Color base) {
    return List.generate(
      8,
      (i) => Color.lerp(base, Colors.white, (i + 1) / 12.0)!,
    );
  }

  static const List<Color> baseColors = [
    Color(0xFF1E88E5), // Blue - initial default
    Color(0xFFE53935), // Red
    Color(0xFF7CB342), // Green
    Color(0xFFFDD835), // Yellow
    Color(0xFF8E24AA), // Purple
    Color(0xFFFFA726), // Orange
    Color(0xFFEC407A), // Pink
    Color(0xFF6D4C41), // Brown
    Color(0xFF00ACC1), // Cyan
    Color(0xFF3949AB), // Indigo
    Color(0xFF00897B), // Teal
    Color(0xFF5E35B1), // Deep Purple
    Color(0xFFD81B60), // Deep Pink
    Color(0xFFFB8C00), // Deep Orange
    Color(0xFF43A047), // Dark Green
    Color(0xFFA1887F), // Soft Brown (Taupe)
    Color(0xFF9E9D24), // Olive
    Color(0xFF6A1B9A), // Dark Violet
    Color(0xFF26A69A), // Turquoise
    Color(0xFFBDBDBD), // Grey
    Color(0xFF000000), // Black
  ];

  static const Map<int, String> _baseColorNames = {
    0xFF1E88E5: 'Blue',
    0xFFE53935: 'Red',
    0xFF7CB342: 'Green',
    0xFFFDD835: 'Yellow',
    0xFF8E24AA: 'Purple',
    0xFFFFA726: 'Orange',
    0xFFEC407A: 'Pink',
    0xFF6D4C41: 'Brown',
    0xFF00ACC1: 'Cyan',
    0xFF3949AB: 'Indigo',
    0xFF00897B: 'Teal',
    0xFF5E35B1: 'Deep Purple',
    0xFFD81B60: 'Deep Pink',
    0xFFFB8C00: 'Deep Orange',
    0xFF43A047: 'Dark Green',
    0xFFA1887F: 'Taupe',
    0xFF9E9D24: 'Olive',
    0xFF6A1B9A: 'Dark Violet',
    0xFF26A69A: 'Turquoise',
    0xFFBDBDBD: 'Grey',
    0xFF000000: 'Black',
    0xFFFFFFFF: 'White',
  };

  /// Returns a human-readable color name for accessibility announcements.
  static String colorNameFor(Color color) {
    final named = _baseColorNames[color.toARGB32()];
    if (named != null) return named;
    return 'Custom color';
  }

  @override
  State<DrawingToolsAndPaletteWidget> createState() =>
      _DrawingToolsAndPaletteWidgetState();
}

class _DrawingToolsAndPaletteWidgetState
    extends State<DrawingToolsAndPaletteWidget> {
  final GlobalKey<TooltipState> _helpTooltipKey = GlobalKey<TooltipState>();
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
  void didUpdateWidget(covariant DrawingToolsAndPaletteWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedColor != oldWidget.selectedColor &&
        widget.selectedColor != _selectedShadeColor) {
      _selectedBaseColor = widget.selectedColor;
      _selectedShadeColor = widget.selectedColor;
      _shades = DrawingToolsAndPaletteWidget.generateShades(_selectedBaseColor);
    }
  }

  void _selectBaseColor(Color base) {
    setState(() {
      _selectedBaseColor = base;
      _selectedShadeColor = base;
      _shades = DrawingToolsAndPaletteWidget.generateShades(base);
    });
    widget.onColorSelected(base);
  }

  void _selectShade(Color shade) {
    setState(() {
      _selectedShadeColor = shade;
    });
    widget.onColorSelected(shade);
  }

  @override
  Widget build(BuildContext context) {
    final isEraser = widget.selectedTool == 'eraser';
    final isFill = widget.selectedTool == 'bucket_fill';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
      decoration: BoxDecoration(
        color: AppColors.dockSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.dockBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDockHeader(isEraser: isEraser, isFill: isFill),
          const SizedBox(height: 6),
          _buildToolRow(),
          const SizedBox(height: 8),
          _buildShadesSlot(isEraser: isEraser),
          const SizedBox(height: 6),
          _buildPaletteRow(),
        ],
      ),
    );
  }

  Widget _buildDockHeader({required bool isEraser, required bool isFill}) {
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
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMediumEmphasisLight,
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
                  color: AppColors.controlSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.dockBorder),
                ),
                child: const Icon(
                  Icons.help_outline_rounded,
                  size: 18,
                  color: AppColors.textMediumEmphasisLight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: DrawingToolsAndPaletteWidget.tools
            .map((t) => _buildToolButton(t))
            .toList(),
      ),
    );
  }

  Widget _buildToolButton(({String name, String label, String icon}) tool) {
    final isSelected = widget.selectedTool == tool.name ||
        (tool.name == 'pattern' && widget.selectedTool.startsWith('pattern'));
    final activeAccent = tool.name == 'eraser'
        ? AppColors.primary
        : _resolveToolAccent(_selectedShadeColor);
    final sizeHint = isSelected && tool.name != 'bucket_fill'
        ? (widget.isDesktop
            ? 'Double tap to adjust size'
            : 'Long press to adjust size')
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '${tool.label} tool',
        hint: sizeHint,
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
              } else if (_selectedBaseColor == const Color(0xFFFFFFFF)) {
                _selectBaseColor(const Color(0xFF1E88E5));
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
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minWidth: 58, minHeight: 68),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryLight.withValues(alpha: 0.72)
                    : AppColors.controlSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.dockBorder,
                  width: isSelected ? 1.8 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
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
                      if (tool.name == 'pattern' &&
                          isSelected &&
                          widget.selectedPatternIndex != null &&
                          widget.selectedPatternIndex! >= 0 &&
                          widget.selectedPatternIndex! <
                              AppAssets.patternIcons.length)
                        Positioned(
                          top: -3,
                          right: -5,
                          child: Container(
                            width: 15,
                            height: 15,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.white,
                              border: Border.all(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                            child: ClipOval(
                              child: SvgPicture.asset(
                                AppAssets
                                    .patternIcons[widget.selectedPatternIndex!],
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tool.label,
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textHighEmphasisLight,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: isSelected ? 18 : 0,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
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
  }

  Widget _buildShadesSlot({required bool isEraser}) {
    final baseName =
        DrawingToolsAndPaletteWidget.colorNameFor(_selectedBaseColor);

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.controlSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.dockBorder),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: isEraser
            ? Padding(
                key: const ValueKey('eraser-bar'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: _ToolIconGlyph(
                        toolName: 'eraser',
                        isSelected: true,
                        accentColor: AppColors.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Pick any color below to resume painting',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMediumEmphasisLight,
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

  Widget _buildPaletteRow() {
    return SizedBox(
      height: 50,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: DrawingToolsAndPaletteWidget.baseColors.map((color) {
            final isSelected = _selectedBaseColor == color;
            return _SwatchWell(
              color: color,
              semanticLabel:
                  DrawingToolsAndPaletteWidget.colorNameFor(color),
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
  final int? selectedPatternIndex;

  const LandscapeToolRail({
    super.key,
    required this.selectedTool,
    required this.onToolSelected,
    required this.onWidthAdjustment,
    this.isDesktop = false,
    this.selectedColor,
    this.brushWidth,
    this.selectedPatternIndex,
  });

  @override
  State<LandscapeToolRail> createState() => _LandscapeToolRailState();
}

class _LandscapeToolRailState extends State<LandscapeToolRail> {
  final GlobalKey<TooltipState> _helpTooltipKey = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) {
    final activeAccent = widget.selectedTool == 'eraser'
        ? AppColors.primary
        : _resolveToolAccent(widget.selectedColor ?? AppColors.primary);
    final helpMessage = kIsWeb || widget.isDesktop
        ? 'Double-tap a brush to adjust its size'
        : 'Long-press a brush to adjust its size';

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 84, maxWidth: 112),
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 6, 4, 10),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.dockSurface,
          borderRadius: BorderRadius.circular(22),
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
          mainAxisSize: MainAxisSize.max,
          children: [
            if (widget.selectedTool != 'bucket_fill')
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _BrushSizePill(
                  width: widget.brushWidth,
                  color: widget.selectedTool == 'eraser'
                      ? AppColors.white
                      : (widget.selectedColor ?? AppColors.primary),
                  isEraser: widget.selectedTool == 'eraser',
                  compact: true,
                  onTap: widget.onWidthAdjustment,
                ),
              )
            else
              Tooltip(
                key: _helpTooltipKey,
                message: helpMessage,
                child: IconButton(
                  tooltip: 'Brush size help',
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _helpTooltipKey.currentState?.ensureTooltipVisible();
                  },
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    size: 20,
                    color: AppColors.textMediumEmphasisLight,
                  ),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: DrawingToolsAndPaletteWidget.tools.map((tool) {
                    final isSelected = widget.selectedTool == tool.name ||
                        (tool.name == 'pattern' &&
                            widget.selectedTool.startsWith('pattern'));
                    final sizeHint = isSelected && tool.name != 'bucket_fill'
                        ? (widget.isDesktop
                            ? 'Double tap to adjust size'
                            : 'Long press to adjust size')
                        : null;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Semantics(
                        button: true,
                        selected: isSelected,
                        label: '${tool.label} tool',
                        hint: sizeHint,
                        excludeSemantics: true,
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              widget.onToolSelected(tool.name);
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
                                    ? AppColors.primaryLight
                                        .withValues(alpha: 0.72)
                                    : AppColors.controlSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.dockBorder,
                                  width: isSelected ? 1.8 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      _ToolIconGlyph(
                                        toolName: tool.name,
                                        isSelected: isSelected,
                                        accentColor: tool.name == 'eraser'
                                            ? AppColors.primary
                                            : activeAccent,
                                        size: 22,
                                      ),
                                      if (tool.name == 'pattern' &&
                                          isSelected &&
                                          widget.selectedPatternIndex != null &&
                                          widget.selectedPatternIndex! >= 0 &&
                                          widget.selectedPatternIndex! <
                                              AppAssets.patternIcons.length)
                                        Positioned(
                                          top: -3,
                                          right: -6,
                                          child: Container(
                                            width: 13,
                                            height: 13,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: AppColors.white,
                                              border: Border.all(
                                                color: AppColors.primary,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: ClipOval(
                                              child: SvgPicture.asset(
                                                AppAssets.patternIcons[
                                                    widget
                                                        .selectedPatternIndex!],
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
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
                                          ? AppColors.primary
                                          : AppColors.textHighEmphasisLight,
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
    final shades = _shades;
    final baseName =
        DrawingToolsAndPaletteWidget.colorNameFor(_selectedBaseColor);

    return Container(
      margin: const EdgeInsets.fromLTRB(4, 6, 10, 10),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.dockSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.dockBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.onPrimaryLight.withValues(alpha: 0.08),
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
                color: AppColors.controlSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.dockBorder),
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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: DrawingToolsAndPaletteWidget.baseColors.map((color) {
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
                        _shades =
                            DrawingToolsAndPaletteWidget.generateShades(color);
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

Color _resolveToolAccent(Color brushColor) {
  // Effective light background of the selected tool chip (#FFF0F5).
  const selectedBg = Color(0xFFFFF0F5);
  if (_contrastRatio(brushColor, selectedBg) < 3.0) {
    return AppColors.primary;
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
    return Semantics(
      label: isEraser ? 'Active tool: Eraser' : 'Selected color: $colorLabel',
      excludeSemantics: true,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: isEraser || color.computeLuminance() > 0.8
                ? AppColors.controlBorderStrong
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
                  color: AppColors.controlSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.controlBorderStrong),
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
                                color: AppColors.neutralGray,
                                width: 1,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      compact ? '$displayWidth' : '$displayWidth px',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                        color: AppColors.textHighEmphasisLight,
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
    final ringColor = color.computeLuminance() > 0.72
        ? AppColors.primary
        : color;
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
    final color = isSelected
        ? accentColor
        : AppColors.textHighEmphasisLight.withValues(alpha: 0.85);

    if (toolName == 'eraser') {
      return CustomPaint(
        size: Size.square(size),
        painter: _EraserGlyphPainter(
          strokeColor: isSelected
              ? AppColors.primary
              : AppColors.textHighEmphasisLight,
          accentFill: isSelected
              ? AppColors.primaryLight
              : AppColors.borderSide,
        ),
      );
    }

    final IconData iconData = switch (toolName) {
      'bucket_fill' => Icons.format_color_fill_rounded,
      'pencil' => Icons.edit_rounded,
      'brush' => Icons.brush_rounded,
      'glitter' => Icons.auto_awesome_rounded,
      'pattern' => Icons.grid_view_rounded,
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
