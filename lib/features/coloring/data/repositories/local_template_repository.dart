import 'package:coloring_book_app/core/constants/app_assets.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_tag.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bundled SVG template catalog and SharedPreferences-backed favorites store.
class LocalTemplateRepository implements TemplateRepository {
  static const String _favoritesKey = 'coloring_favorite_template_ids';

  static const List<ColoringTag> _tags = [
    ColoringTag(id: 1, name: 'Animals'),
    ColoringTag(id: 2, name: 'Nature'),
    ColoringTag(id: 3, name: 'Space'),
    ColoringTag(id: 4, name: 'Ocean'),
    ColoringTag(id: 5, name: 'Home'),
    ColoringTag(id: 6, name: 'Food'),
  ];

  static const List<ColoringTemplate> _templates = [
    ColoringTemplate(
      id: 'penguin',
      title: 'Playful Penguin',
      svgSource: AppAssets.penguinPage,
      tagIds: [1, 4],
      difficulty: 'Medium',
      categoryLabel: 'Animals',
      estimatedMinutes: 20,
      description: 'Crisp layered penguin linework ideal for soft brush fades.',
    ),
    ColoringTemplate(
      id: 'rocket_adventure',
      title: 'Rocket Adventure',
      svgSource: AppAssets.rocketPage,
      tagIds: [3],
      difficulty: 'Easy',
      categoryLabel: 'Space',
      estimatedMinutes: 15,
      description: 'Stars, rings, and a retro spacecraft ready for bold fills.',
    ),
    ColoringTemplate(
      id: 'happy_butterfly',
      title: 'Garden Butterfly',
      svgSource: AppAssets.butterflyPage,
      tagIds: [1, 2],
      difficulty: 'Medium',
      categoryLabel: 'Nature',
      estimatedMinutes: 18,
      description: 'Symmetrical butterfly wings surrounded by botanical blooms.',
    ),
    ColoringTemplate(
      id: 'sunny_sailboat',
      title: 'Sunny Sailboat',
      svgSource: AppAssets.sailboatPage,
      tagIds: [4, 2],
      difficulty: 'Easy',
      categoryLabel: 'Ocean',
      estimatedMinutes: 12,
      description: 'Calm rolling waves, crisp sails, and coastal skies.',
    ),
    ColoringTemplate(
      id: 'friendly_dino',
      title: 'Friendly Dino',
      svgSource: AppAssets.dinoPage,
      tagIds: [1, 2],
      difficulty: 'Easy',
      categoryLabel: 'Animals',
      estimatedMinutes: 15,
      description: 'Gentle prehistoric companion framed by ferns and clouds.',
    ),
    ColoringTemplate(
      id: 'cozy_house',
      title: 'Cozy Cottage',
      svgSource: AppAssets.housePage,
      tagIds: [5, 2],
      difficulty: 'Easy',
      categoryLabel: 'Home',
      estimatedMinutes: 15,
      description: 'Warm garden cottage with chimney tiles and timber beams.',
    ),
    ColoringTemplate(
      id: 'sweet_cupcake',
      title: 'Sweet Cupcake',
      svgSource: AppAssets.cupcakePage,
      tagIds: [6],
      difficulty: 'Easy',
      categoryLabel: 'Food',
      estimatedMinutes: 10,
      description: 'Swirled frosting, cherry topper, and playful sprinkles.',
    ),
  ];

  @override
  Future<List<ColoringTag>> getTags() async => _tags;

  @override
  Future<List<ColoringTemplate>> getTemplates({List<int>? tagIds}) async {
    if (tagIds == null || tagIds.isEmpty) {
      return _templates;
    }
    return _templates
        .where((t) => t.tagIds.any(tagIds.contains))
        .toList(growable: false);
  }

  @override
  Future<Set<String>> getFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoritesKey) ?? const []).toSet();
  }

  @override
  Future<Set<String>> toggleFavorite(String templateId) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_favoritesKey) ?? const []).toSet();
    if (!current.add(templateId)) {
      current.remove(templateId);
    }
    await prefs.setStringList(_favoritesKey, current.toList());
    return current;
  }
}
