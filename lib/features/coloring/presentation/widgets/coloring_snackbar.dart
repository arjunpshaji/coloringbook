import 'dart:async';
import 'dart:math' as math;

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic type for [ColoringSnackbar], selecting icon and accent tint.
enum ColoringSnackbarType { success, error, warning, info, loading }

/// Floating card snackbar used across the coloring experience.
class ColoringSnackbar {
  ColoringSnackbar._();

  static const double _maxWidth = 480;
  static const double _sideMargin = 16;

  static OverlayEntry? _overlayEntry;
  static Timer? _overlayTimer;

  static void show(
    BuildContext context, {
    required String message,
    ColoringSnackbarType type = ColoringSnackbarType.info,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
    bool useRootOverlay = false,
  }) {
    if (!context.mounted) return;
    if (useRootOverlay) {
      _showInOverlay(context, message, type, duration, actionLabel, onAction);
      return;
    }

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final bool isWide = screenWidth > _maxWidth + _sideMargin * 2;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: ColoringSnackbarCardWidget(
            message: message,
            type: type,
            actionLabel: actionLabel,
            onAction: onAction == null
                ? null
                : () {
                    messenger.hideCurrentSnackBar();
                    onAction();
                  },
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: EdgeInsets.zero,
          behavior: SnackBarBehavior.floating,
          width: isWide ? _maxWidth : null,
          margin: isWide
              ? null
              : const EdgeInsets.fromLTRB(
                  _sideMargin,
                  0,
                  _sideMargin,
                  _sideMargin,
                ),
          duration: duration,
        ),
      );
  }

  static void hide(BuildContext context) {
    _removeOverlay();
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  }

  static void _showInOverlay(
    BuildContext context,
    String message,
    ColoringSnackbarType type,
    Duration duration,
    String? actionLabel,
    VoidCallback? onAction,
  ) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _removeOverlay();

    final entry = OverlayEntry(
      builder: (context) {
        final media = MediaQuery.of(context);
        final width = math.min(_maxWidth, media.size.width - _sideMargin * 2);
        return Positioned(
          left: (media.size.width - width) / 2,
          width: width,
          bottom: media.padding.bottom + _sideMargin,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 24),
                child: child,
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ColoringSnackbarCardWidget(
                message: message,
                type: type,
                actionLabel: actionLabel,
                onAction: onAction == null
                    ? null
                    : () {
                        _removeOverlay();
                        onAction();
                      },
              ),
            ),
          ),
        );
      },
    );
    _overlayEntry = entry;
    overlay.insert(entry);
    _overlayTimer = Timer(duration, _removeOverlay);
  }

  static void _removeOverlay() {
    _overlayTimer?.cancel();
    _overlayTimer = null;
    _overlayEntry?.remove();
    _overlayEntry = null;
  }
}

class ColoringSnackbarCardWidget extends StatelessWidget {
  const ColoringSnackbarCardWidget({
    super.key,
    required this.message,
    required this.type,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final ColoringSnackbarType type;
  final String? actionLabel;
  final VoidCallback? onAction;

  Color get _accent => switch (type) {
        ColoringSnackbarType.success => AppColors.toolGreen,
        ColoringSnackbarType.error => AppColors.toolRed,
        ColoringSnackbarType.warning => AppColors.toolOrange,
        ColoringSnackbarType.info => AppColors.primary,
        ColoringSnackbarType.loading => AppColors.primary,
      };

  Color get _background => Color.alphaBlend(
        switch (type) {
          ColoringSnackbarType.success => AppColors.toolGreen,
          ColoringSnackbarType.error => AppColors.toolRed,
          ColoringSnackbarType.warning => AppColors.toolOrange,
          ColoringSnackbarType.info => AppColors.primaryColorLight,
          ColoringSnackbarType.loading => AppColors.primaryColorLight,
        }
            .withValues(alpha: 0.46),
        AppColors.white,
      );

  IconData get _icon => switch (type) {
        ColoringSnackbarType.success => Icons.check_rounded,
        ColoringSnackbarType.error => Icons.priority_high_rounded,
        ColoringSnackbarType.warning => Icons.warning_amber_rounded,
        ColoringSnackbarType.info => Icons.palette_rounded,
        ColoringSnackbarType.loading => Icons.palette_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final accent = _accent;
    final bool hasAction = actionLabel != null && onAction != null;

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: type == ColoringSnackbarType.loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      )
                    : Icon(_icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurfaceLight,
                    height: 1.25,
                  ),
                ),
              ),
              if (hasAction) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(
                      fontFamily: 'Fredoka',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
