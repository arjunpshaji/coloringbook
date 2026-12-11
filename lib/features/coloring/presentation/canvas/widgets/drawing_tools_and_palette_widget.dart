import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Dock / rails containing the 7 coloring tools, tooltip helper, 21 base
/// swatches, and dynamic 8-tint shade bar.
///
/// Uses an adaptive portrait bottom dock or adaptive landscape side rails
/// (avoiding RotatedBox hacks so text, tooltips, and scrolling remain natural).
class DrawingToolsAndPaletteWidget extends StatefulWidget {
  final String selectedTool;
  final Color selectedColor;
  final ValueChanged<String> onToolSelected;
  final ValueChanged<Color> onColorSelected;
  final VoidCallback onWidthAdjustment;
  final bool isDesktop;

  const DrawingToolsAndPaletteWidget({
    super.key,
    required this.selectedTool,
    required this.selectedColor,
    required this.onToolSelected,
    required this.onColorSelected,
    required this.onWidthAdjustment,
    this.isDesktop = false,
  });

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

  @override
  State<DrawingToolsAndPaletteWidget> createState() =>
      _DrawingToolsAndPaletteWidgetState();
}

class _DrawingToolsAndPaletteWidgetState
    extends State<DrawingToolsAndPaletteWidget> {
  late Color _selectedBaseColor;
  late Color _selectedShadeColor;

  static const List<({String name, String label, String icon})> _tools = [
    (name: 'eraser', label: 'Eraser', icon: AppAssets.eraserIcon),
    (name: 'bucket_fill', label: 'Fill', icon: AppAssets.paintTubeIcon),
    (name: 'pencil', label: 'Pencil', icon: AppAssets.pencilIcon),
    (name: 'brush', label: 'Brush', icon: AppAssets.brushIcon),
    (name: 'glitter', label: 'Glitter', icon: AppAssets.glitterIcon),
    (name: 'pattern', label: 'Pattern', icon: AppAssets.patternIcon),
    (name: 'marker', label: 'Marker', icon: AppAssets.markerIcon),
  ];

  @override
  void initState() {
    super.initState();
    _selectedBaseColor = widget.selectedColor;
    _selectedShadeColor = widget.selectedColor;
  }

  List<Color> _generateShades(Color base) {
    return List.generate(
      8,
      (i) => Color.lerp(base, Colors.white, (i + 1) / 12.0)!,
    );
  }

  void _selectBaseColor(Color base) {
    setState(() {
      _selectedBaseColor = base;
      _selectedShadeColor = base;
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Tooltip(
            triggerMode: TooltipTriggerMode.tap,
            preferBelow: false,
            waitDuration: const Duration(milliseconds: 200),
            showDuration: const Duration(seconds: 5),
            message: kIsWeb || widget.isDesktop
                ? 'Double-tap the selected brush to adjust its size'
                : 'Long-press the selected brush to adjust its size',
            enableFeedback: true,
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 24,
              width: 24,
              child: SvgPicture.asset(AppAssets.toolTipIcon),
            ),
          ),
        ),
        _buildToolRow(),
        if (widget.selectedTool != 'eraser') _buildShadesRow(),
        const SizedBox(height: 6),
        _buildPaletteRow(),
      ],
    );
  }

  Widget _buildToolRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: _tools.map((t) => _buildToolButton(t)).toList(),
      ),
    );
  }

  Widget _buildToolButton(({String name, String label, String icon}) tool) {
    final isSelected = widget.selectedTool == tool.name ||
        (tool.name == 'pattern' && widget.selectedTool.startsWith('pattern'));

    return Padding(
      padding: const EdgeInsets.only(right: 12, top: 8, bottom: 4),
      child: GestureDetector(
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.only(top: 10),
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.cardLight : AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryVariantLight
                      : Colors.grey.shade300,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Center(
                    child: Image.asset(
                      tool.icon,
                      height: isSelected ? 36 : 30,
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      top: -16,
                      right: -6,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tool.label,
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? AppColors.primaryVariantLight
                    : AppColors.textMediumEmphasisLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShadesRow() {
    final shades = _generateShades(_selectedBaseColor);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _selectedBaseColor == const Color(0xFFFFFFFF)
              ? AppColors.borderSide
              : _selectedBaseColor,
        ),
      ),
      height: 55,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: shades.map((shade) {
          final isSelected = _selectedShadeColor == shade;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                _selectShade(shade);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isSelected ? 44 : 32,
                height: isSelected ? 44 : 32,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isSelected)
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: shade, width: 3),
                        ),
                      ),
                    Container(
                      width: isSelected ? 24 : 32,
                      height: isSelected ? 24 : 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: shade,
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.08),
                          width: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPaletteRow() {
    return SizedBox(
      height: 54,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 4),
        child: Row(
          spacing: 14,
          children: DrawingToolsAndPaletteWidget.baseColors.map((color) {
            final isSelected = _selectedBaseColor == color;
            return GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                _selectBaseColor(color);
                if (widget.selectedTool == 'eraser' &&
                    color != const Color(0xFFFFFFFF)) {
                  widget.onToolSelected('brush');
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isSelected ? 48 : 34,
                height: isSelected ? 48 : 34,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isSelected)
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: _selectedBaseColor,
                            width: 3,
                          ),
                        ),
                      ),
                    Container(
                      width: isSelected ? 26 : 34,
                      height: isSelected ? 26 : 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Adaptive vertical tool rail & vertical color rail for landscape screens.
class LandscapeToolRail extends StatelessWidget {
  final String selectedTool;
  final ValueChanged<String> onToolSelected;
  final VoidCallback onWidthAdjustment;
  final bool isDesktop;

  const LandscapeToolRail({
    super.key,
    required this.selectedTool,
    required this.onToolSelected,
    required this.onWidthAdjustment,
    this.isDesktop = false,
  });

  static const List<({String name, String label, String icon})> _tools = [
    (name: 'eraser', label: 'Eraser', icon: AppAssets.eraserIcon),
    (name: 'bucket_fill', label: 'Fill', icon: AppAssets.paintTubeIcon),
    (name: 'pencil', label: 'Pencil', icon: AppAssets.pencilIcon),
    (name: 'brush', label: 'Brush', icon: AppAssets.brushIcon),
    (name: 'glitter', label: 'Glitter', icon: AppAssets.glitterIcon),
    (name: 'pattern', label: 'Pattern', icon: AppAssets.patternIcon),
    (name: 'marker', label: 'Marker', icon: AppAssets.markerIcon),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 82,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Tooltip(
            triggerMode: TooltipTriggerMode.tap,
            message: kIsWeb || isDesktop
                ? 'Double-tap selected brush for size'
                : 'Long-press selected brush for size',
            child: SizedBox(
              height: 22,
              width: 22,
              child: SvgPicture.asset(AppAssets.toolTipIcon),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: _tools.map((tool) {
                  final isSelected = selectedTool == tool.name ||
                      (tool.name == 'pattern' &&
                          selectedTool.startsWith('pattern'));
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onToolSelected(tool.name);
                      },
                      onLongPress: isDesktop
                          ? null
                          : () {
                              if (isSelected && tool.name != 'bucket_fill') {
                                onWidthAdjustment();
                              }
                            },
                      onDoubleTap: isDesktop
                          ? () {
                              if (isSelected && tool.name != 'bucket_fill') {
                                onWidthAdjustment();
                              }
                            }
                          : null,
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 50,
                            height: 48,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.cardLight
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryVariantLight
                                    : Colors.grey.shade300,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Center(
                                  child: Image.asset(
                                    tool.icon,
                                    height: isSelected ? 32 : 26,
                                  ),
                                ),
                                if (isSelected)
                                  Positioned(
                                    top: -6,
                                    right: -6,
                                    child: Container(
                                      width: 16,
                                      height: 16,
                                      decoration: const BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        size: 11,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tool.label,
                            style: TextStyle(
                              fontFamily: 'Fredoka',
                              fontSize: 10,
                              color: isSelected
                                  ? AppColors.primaryVariantLight
                                  : AppColors.textMediumEmphasisLight,
                            ),
                          ),
                        ],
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
  late Color _selectedBaseColor;
  late Color _selectedShadeColor;

  @override
  void initState() {
    super.initState();
    _selectedBaseColor = widget.selectedColor;
    _selectedShadeColor = widget.selectedColor;
  }

  List<Color> _generateShades(Color base) {
    return List.generate(
      8,
      (i) => Color.lerp(base, Colors.white, (i + 1) / 12.0)!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shades = _generateShades(_selectedBaseColor);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.selectedTool != 'eraser')
            Container(
              width: 44,
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _selectedBaseColor == const Color(0xFFFFFFFF)
                      ? AppColors.borderSide
                      : _selectedBaseColor,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: shades.map((shade) {
                  final isSelected = _selectedShadeColor == shade;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedShadeColor = shade);
                      widget.onColorSelected(shade);
                    },
                    child: Container(
                      width: isSelected ? 28 : 22,
                      height: isSelected ? 28 : 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: shade,
                        border: isSelected
                            ? Border.all(color: AppColors.primary, width: 2.5)
                            : Border.all(
                                color: Colors.black.withValues(alpha: 0.08),
                                width: 0.5,
                              ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          SizedBox(
            width: 46,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: DrawingToolsAndPaletteWidget.baseColors.map((color) {
                  final isSelected = _selectedBaseColor == color;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _selectedBaseColor = color;
                          _selectedShadeColor = color;
                        });
                        widget.onColorSelected(color);
                        if (widget.selectedTool == 'eraser' &&
                            color != const Color(0xFFFFFFFF)) {
                          widget.onToolSelected('brush');
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: isSelected ? 38 : 30,
                        height: isSelected ? 38 : 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.7),
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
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
