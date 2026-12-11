import 'dart:math';

import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Windowed pagination bar matching the reference design.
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
                onTap: canGoPrevious
                    ? () => onIndexClicked
                        ?.call(_pageToOffset(currentDisplayPage - 1))
                    : null,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back_ios,
                        color: AppColors.primary, size: 18),
                    Text(
                      'Previous',
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              spacing: 8,
              children: [
                for (int i = windowStartPage; i <= windowEndPage; i++)
                  InkWell(
                    onTap: i == currentDisplayPage
                        ? null
                        : () => onIndexClicked?.call(_pageToOffset(i)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: i == currentDisplayPage
                            ? AppColors.paginationActive
                            : null,
                        borderRadius: BorderRadius.circular(8),
                        border: i == currentDisplayPage
                            ? null
                            : Border.all(color: AppColors.borderSide),
                      ),
                      child: Text(
                        i.toString(),
                        style: const TextStyle(
                          fontFamily: 'Fredoka',
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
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
                onTap: canGoNext
                    ? () => onIndexClicked
                        ?.call(_pageToOffset(currentDisplayPage + 1))
                    : null,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Next',
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios,
                        color: AppColors.primary, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
