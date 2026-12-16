import 'dart:async';

import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Tactile paper card for a coloring page or saved creation in Dabble style.
class IllustrationCardWidget extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String? metaLabel;
  final String? svgAssetPath;
  final Uint8List? previewBytes;
  final VoidCallback onTap;
  final bool isColored;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onDelete;

  const IllustrationCardWidget({
    super.key,
    required this.title,
    this.subtitle,
    this.metaLabel,
    this.svgAssetPath,
    this.previewBytes,
    required this.onTap,
    this.isColored = false,
    this.isFavorite = false,
    this.onFavoriteToggle,
    this.onDelete,
  });

  @override
  State<IllustrationCardWidget> createState() => _IllustrationCardWidgetState();
}

class _IllustrationCardWidgetState extends State<IllustrationCardWidget>
    with SingleTickerProviderStateMixin {
  Timer? _debounceTimer;
  late final AnimationController _heartController;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      lowerBound: 0.85,
      upperBound: 1.2,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _heartController.dispose();
    super.dispose();
  }

  void _onFavoriteTap() {
    _heartController.forward(from: 0.85).then((_) {
      if (mounted) _heartController.animateBack(1.0, curve: Curves.elasticOut);
    });
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 250), () {
      HapticFeedback.lightImpact();
      widget.onFavoriteToggle?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ext = DabbleThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface =
        isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceLight;
    final wellSurface = ext.cardWellSurface;
    final hairline = ext.hairlineBorder;

    return DabblePressScale(
      pressedScale: 0.96,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: DabbleMotion.stateChangeDuration,
          curve: DabbleMotion.stateChangeCurve,
          margin: const EdgeInsets.all(6),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered ? scheme.primary : hairline,
              width: 1,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.1),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onTap();
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: wellSurface,
                    border: Border(bottom: BorderSide(color: hairline)),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: _buildThumbnail(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.isColored)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Colored',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ),
                      if (widget.onFavoriteToggle != null)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: ScaleTransition(
                            scale: _heartController,
                            child: IconButton(
                              tooltip: widget.isFavorite
                                  ? 'Remove ${widget.title} from favorites'
                                  : 'Add ${widget.title} to favorites',
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: _onFavoriteTap,
                              icon: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: cardSurface.withValues(alpha: 0.94),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: hairline),
                                ),
                                padding: const EdgeInsets.all(6),
                                child: SvgPicture.asset(
                                  widget.isFavorite
                                      ? AppAssets.likeIcon
                                      : AppAssets.unlikeIcon,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (widget.onDelete != null)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: IconButton(
                            tooltip: 'Delete ${widget.title}',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              widget.onDelete!();
                            },
                            icon: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: cardSurface.withValues(alpha: 0.94),
                                shape: BoxShape.circle,
                                border: Border.all(color: hairline),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.toolRed,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (widget.subtitle != null || widget.metaLabel != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (widget.subtitle != null)
                            Expanded(
                              child: Text(
                                widget.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          if (widget.metaLabel != null)
                            Text(
                              widget.metaLabel!,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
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

  Widget _buildThumbnail() {
    if (widget.previewBytes != null) {
      return Image.memory(
        widget.previewBytes!,
        fit: BoxFit.contain,
      );
    }
    if (widget.svgAssetPath != null) {
      return SvgPicture.asset(
        widget.svgAssetPath!,
        fit: BoxFit.contain,
      );
    }
    return const Icon(Icons.image_outlined, size: 44, color: AppColors.neutralGray);
  }
}
