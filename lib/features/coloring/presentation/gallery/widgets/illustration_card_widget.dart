import 'dart:async';

import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Card representing a coloring page (either blank SVG template or saved PNG).
class IllustrationCardWidget extends StatefulWidget {
  final String title;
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
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: Container(
        margin: const EdgeInsets.all(6),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: _buildThumbnail(),
                    ),
                  ),
                  if (widget.isColored)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Colored',
                          style: TextStyle(
                            fontFamily: 'Fredoka',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  if (widget.onFavoriteToggle != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: ScaleTransition(
                        scale: _heartController,
                        child: GestureDetector(
                          onTap: _onFavoriteTap,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.9),
                              shape: BoxShape.circle,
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
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onDelete!();
                        },
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.cardLight,
              ),
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textHighEmphasisLight,
                ),
              ),
            ),
          ],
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
    return const Icon(Icons.image_outlined, size: 48, color: AppColors.borderSide);
  }
}
