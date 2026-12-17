import 'package:coloring_book_app/features/auth/data/local_auth_repository.dart';
import 'package:coloring_book_app/features/auth/domain/models/studio_user.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_artwork_storage_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_template_repository.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_export_service.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_share_service.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_tag.dart';
import 'package:coloring_book_app/features/coloring/domain/models/coloring_template.dart';
import 'package:coloring_book_app/features/coloring/domain/models/saved_artwork.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---------------------------------------------------------------------------
// Core Repositories & Platform Services
// ---------------------------------------------------------------------------

final templateRepositoryProvider = Provider<TemplateRepository>(
  (ref) => LocalTemplateRepository(),
);

final storageRepositoryProvider = Provider<ArtworkStorageRepository>(
  (ref) => LocalArtworkStorageRepository(),
);

final exportServiceProvider = Provider<GalleryExportService>(
  (ref) => PlatformExportService(),
);

final shareServiceProvider = Provider<ShareService>(
  (ref) => PlatformShareService(),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repo = LocalAuthRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

// ---------------------------------------------------------------------------
// Authentication Stream
// ---------------------------------------------------------------------------

/// Emits the synchronous current user first and then subscribes to live auth
/// transitions so UI stays in sync without per-screen StreamSubscriptions.
final authUserProvider = StreamProvider<StudioUser?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentUser;
  yield* repo.authStateChanges;
});

// ---------------------------------------------------------------------------
// Catalog, Tags & Favorites (cached across tabs)
// ---------------------------------------------------------------------------

final templatesProvider = FutureProvider<List<ColoringTemplate>>((ref) {
  return ref.watch(templateRepositoryProvider).getTemplates();
});

final tagsProvider = FutureProvider<List<ColoringTag>>((ref) {
  return ref.watch(templateRepositoryProvider).getTags();
});

class FavoritesNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() {
    return ref.watch(templateRepositoryProvider).getFavoriteIds();
  }

  Future<void> toggle(String templateId) async {
    final previous = state.value ?? <String>{};
    final optimistic = Set<String>.from(previous);
    if (!optimistic.add(templateId)) {
      optimistic.remove(templateId);
    }
    state = AsyncData(optimistic);
    try {
      final updated =
          await ref.read(templateRepositoryProvider).toggleFavorite(templateId);
      state = AsyncData(updated);
    } catch (e, st) {
      final current = Set<String>.from(state.value ?? <String>{});
      if (previous.contains(templateId)) {
        current.add(templateId);
      } else {
        current.remove(templateId);
      }
      state = AsyncData(current);
      Error.throwWithStackTrace(e, st);
    }
  }
}

final favoritesProvider = AsyncNotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);

// ---------------------------------------------------------------------------
// Saved Artworks & Decoded Thumbnails Cache
// ---------------------------------------------------------------------------

@immutable
class ArtworksLibraryState {
  final List<SavedArtwork> artworks;
  final Map<String, Uint8List> previews;
  final Map<String, SavedArtwork> latestByTemplate;

  const ArtworksLibraryState({
    this.artworks = const [],
    this.previews = const {},
    this.latestByTemplate = const {},
  });

  static Map<String, SavedArtwork> indexByTemplate(List<SavedArtwork> items) {
    final map = <String, SavedArtwork>{};
    for (final art in items) {
      map.putIfAbsent(art.templateId, () => art);
    }
    return Map.unmodifiable(map);
  }
}

class ArtworksNotifier extends AsyncNotifier<ArtworksLibraryState> {
  int _generation = 0;

  @override
  Future<ArtworksLibraryState> build() async {
    return _fetchLibrary();
  }

  Future<ArtworksLibraryState> _fetchLibrary() async {
    final storage = ref.watch(storageRepositoryProvider);
    final items = await storage.listArtworks();
    final previewEntries = await Future.wait(
      items.map((art) async {
        try {
          final bytes = await storage.loadPreviewBytes(art);
          return bytes == null ? null : MapEntry(art.id, bytes);
        } catch (e) {
          debugPrint('Failed to load preview for ${art.id}: $e');
          return null;
        }
      }),
    );
    final previews = <String, Uint8List>{
      for (final entry in previewEntries)
        if (entry != null) entry.key: entry.value,
    };
    return ArtworksLibraryState(
      artworks: items,
      previews: Map.unmodifiable(previews),
      latestByTemplate: ArtworksLibraryState.indexByTemplate(items),
    );
  }

  /// Refreshes artwork metadata and thumbnails after a save or reset,
  /// discarding snapshots that predate a mutation such as deletion.
  Future<void> refresh() async {
    final opGeneration = _generation;
    final next = await _fetchLibrary();
    if (!ref.mounted || opGeneration != _generation) return;
    state = AsyncData(next);
  }

  /// Deletes an artwork and updates in-memory caches without re-reading disk.
  Future<void> deleteArtwork(String artworkId) async {
    final storage = ref.read(storageRepositoryProvider);
    await storage.deleteArtwork(artworkId);
    _generation++;
    final current = state.value;
    if (current == null) {
      await refresh();
      return;
    }
    final remaining =
        current.artworks.where((item) => item.id != artworkId).toList();
    final updatedPreviews = Map<String, Uint8List>.from(current.previews)
      ..remove(artworkId);
    state = AsyncData(
      ArtworksLibraryState(
        artworks: remaining,
        previews: Map.unmodifiable(updatedPreviews),
        latestByTemplate: ArtworksLibraryState.indexByTemplate(remaining),
      ),
    );
  }
}

final artworksProvider =
    AsyncNotifierProvider<ArtworksNotifier, ArtworksLibraryState>(
  ArtworksNotifier.new,
);

// ---------------------------------------------------------------------------
// Shell Navigation & Gallery Filter State
// ---------------------------------------------------------------------------

class ShellTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    if (index >= 0 && index < 4) {
      state = index;
    }
  }
}

final shellTabIndexProvider = NotifierProvider<ShellTabNotifier, int>(
  ShellTabNotifier.new,
);
