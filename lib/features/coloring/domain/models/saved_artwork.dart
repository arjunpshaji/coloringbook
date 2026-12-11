/// Represents a locally saved coloring artwork with flattened strokes,
/// diffed region fills, and an exported preview PNG.
class SavedArtwork {
  final String id;
  final String templateId;
  final String title;
  final String svgSource;
  final bool isAssetSvg;
  final String fillsJsonPath;
  final String? strokeLayerPath;
  final String previewPngPath;
  final DateTime updatedAt;

  const SavedArtwork({
    required this.id,
    required this.templateId,
    required this.title,
    required this.svgSource,
    this.isAssetSvg = true,
    required this.fillsJsonPath,
    this.strokeLayerPath,
    required this.previewPngPath,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'title': title,
        'svgSource': svgSource,
        'isAssetSvg': isAssetSvg,
        'fillsJsonPath': fillsJsonPath,
        'strokeLayerPath': strokeLayerPath,
        'previewPngPath': previewPngPath,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory SavedArtwork.fromJson(Map<String, dynamic> json) => SavedArtwork(
        id: json['id'] as String,
        templateId: json['templateId'] as String,
        title: json['title'] as String,
        svgSource: json['svgSource'] as String,
        isAssetSvg: json['isAssetSvg'] as bool? ?? true,
        fillsJsonPath: json['fillsJsonPath'] as String,
        strokeLayerPath: json['strokeLayerPath'] as String?,
        previewPngPath: json['previewPngPath'] as String,
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
