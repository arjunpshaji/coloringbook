/// Represents a coloring book template (bundled asset SVG or remote SVG).
class ColoringTemplate {
  final String id;
  final String title;
  final String svgSource;
  final bool isAssetSvg;
  final List<int> tagIds;
  final String difficulty;
  final String categoryLabel;
  final int estimatedMinutes;
  final String description;

  const ColoringTemplate({
    required this.id,
    required this.title,
    required this.svgSource,
    this.isAssetSvg = true,
    this.tagIds = const [],
    this.difficulty = 'Easy',
    this.categoryLabel = 'Illustration',
    this.estimatedMinutes = 15,
    this.description = '',
  });
}
