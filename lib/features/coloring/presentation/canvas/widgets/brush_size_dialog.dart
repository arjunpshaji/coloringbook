import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Unified brush size picker combining a live color-matched dot preview,
/// fine slider (4–50 px), and quick preset chips (Thin, Medium, Thick, Extra).
class BrushSizePickerContent extends StatefulWidget {
  final double initialWidth;
  final Color brushColor;
  final bool isEraser;
  final ValueChanged<double> onApply;

  const BrushSizePickerContent({
    super.key,
    required this.initialWidth,
    required this.brushColor,
    required this.isEraser,
    required this.onApply,
  });

  @override
  State<BrushSizePickerContent> createState() => _BrushSizePickerContentState();
}

class _BrushSizePickerContentState extends State<BrushSizePickerContent> {
  late double _tempWidth;

  static const List<({String label, double width})> _presets = [
    (label: 'Thin', width: 4.0),
    (label: 'Medium', width: 12.0),
    (label: 'Thick', width: 24.0),
    (label: 'Extra', width: 40.0),
  ];

  @override
  void initState() {
    super.initState();
    _tempWidth = widget.initialWidth.clamp(4.0, 50.0);
  }

  @override
  Widget build(BuildContext context) {
    final previewColor = widget.isEraser ? Colors.white : widget.brushColor;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.dockBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              widget.isEraser ? 'Adjust Eraser Size' : 'Adjust Brush Size',
              style: const TextStyle(
                fontFamily: 'Fredoka',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textHighEmphasisLight,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 70,
            child: Center(
              child: Container(
                width: _tempWidth,
                height: _tempWidth,
                decoration: BoxDecoration(
                  color: previewColor,
                  shape: BoxShape.circle,
                  border: widget.isEraser || previewColor.toARGB32() == 0xFFFFFFFF
                      ? Border.all(color: Colors.grey.shade400, width: 1.5)
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_tempWidth.round()} px',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
              color: AppColors.textGrey,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: widget.isEraser ? 'Eraser size' : 'Brush size',
            child: Slider(
              min: 4,
              max: 50,
              value: _tempWidth,
              activeColor: AppColors.primary,
              inactiveColor: AppColors.primaryLight,
              semanticFormatterCallback: (v) => '${v.round()} pixels',
              onChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => _tempWidth = v);
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _presets.map((preset) {
              final isSelected = (_tempWidth - preset.width).abs() < 0.5;
              return Semantics(
                button: true,
                selected: isSelected,
                label: '${preset.label}, ${preset.width.round()} pixels',
                excludeSemantics: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _tempWidth = preset.width);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        curve: Curves.easeOut,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryLight
                              : AppColors.controlSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.outlineVariant,
                            width: isSelected ? 1.8 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '${preset.label}\n${preset.width.round()}px',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textHighEmphasisLight,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(
                      color: AppColors.outlineVariant,
                      width: 1,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textHighEmphasisLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    widget.onApply(_tempWidth);
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Apply',
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
