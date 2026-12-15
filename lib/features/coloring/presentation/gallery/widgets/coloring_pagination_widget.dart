import 'dart:math';

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Windowed pagination bar styled in Dabble — Mulberry Press pills.
class ColoringBookPaginationWidget extends StatelessWidget {
  final ValueChanged<int>? onIndexClicked;
  final int totalPages;
  final int currentOffset;
  final int pagesPerWindow;
  final int itemsPerPage;

  const ColoringBookPaginationWidget({
    super.key,
    this.onIndexClicked,
    required this.totalPages,
    required this.currentOffset,
    this.pagesPerWindow = 4,
    this.itemsPerPage = 10,
  });

  int get currentDisplayPage => (currentOffset ~/ itemsPerPage) + 1;

  int get windowStartPage {
    if (totalPages <= pagesPerWindow) return 1;
    int start = currentDisplayPage - (pagesPerWindow ~/ 2);
    if (start < 1) start = 1;
    final int end = start + pagesPerWindow - 1;
    if (end > totalPages) {
      start = totalPages - pagesPerWindow + 1;
      if (start < 1) start = 1;
    }
    return start;
  }

  int get windowEndPage => min(windowStartPage + pagesPerWindow - 1, totalPages);

  bool get canGoPrevious => currentDisplayPage > 1;
  bool get canGoNext => currentDisplayPage < totalPages;

  int _pageToOffset(int displayPage) => (displayPage - 1) * itemsPerPage;

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline =
        isDark ? AppColors.darkOutlineVariant : AppColors.outlineVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Visibility(
              visible: canGoPrevious,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: canGoPrevious
                    ? () => onIndexClicked
                        ?.call(_pageToOffset(currentDisplayPage - 1))
                    : null,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_ios_new_rounded,
                          color: scheme.primary, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Previous',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              spacing: 8,
              children: [
                for (int i = windowStartPage; i <= windowEndPage; i++)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: i == currentDisplayPage
                        ? null
                        : () => onIndexClicked?.call(_pageToOffset(i)),
                    child: Container(
                      constraints:
                          const BoxConstraints(minWidth: 42, minHeight: 42),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: i == currentDisplayPage
                            ? scheme.primary
                            : scheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: i == currentDisplayPage
                            ? null
                            : Border.all(color: hairline),
                      ),
                      child: Text(
                        i.toString(),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: i == currentDisplayPage
                              ? scheme.onPrimary
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 8),
            Visibility(
              visible: canGoNext,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: canGoNext
                    ? () => onIndexClicked
                        ?.call(_pageToOffset(currentDisplayPage + 1))
                    : null,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Next',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_ios_rounded,
                          color: scheme.primary, size: 16),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
