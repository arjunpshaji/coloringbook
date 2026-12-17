import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:coloring_book_app/core/theme/studio_color_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Paper texture surface options shown in Studio Settings.
enum PaperGrain {
  warmRag('Warm Rag', AppColors.paperWarmRag),
  coldPress('Cold Press', AppColors.paperColdPress),
  bristol('Bristol', AppColors.paperBristol);

  final String label;
  final Color paperColor;

  const PaperGrain(this.label, this.paperColor);
}

/// Immutable snapshot of user-configurable studio preferences.
///
/// Using value equality enables Riverpod `.select(...)` listeners to rebuild
/// only the widgets affected by a changed field.
@immutable
class StudioPreferencesState {
  static const String keyHaptic = 'dabble_haptic_feedback';
  static const String keyDarkMode = 'dabble_dark_mode';
  static const String keyPaperGrain = 'dabble_paper_grain';
  static const String keyColorTheme = 'dabble_color_theme';
  static const String keyOnboardingComplete = 'dabble_onboarding_complete';

  final bool hapticEnabled;
  final bool darkMode;
  final PaperGrain paperGrain;
  final StudioColorTheme colorTheme;
  final bool hasCompletedOnboarding;
  final bool isLoaded;

  const StudioPreferencesState({
    this.hapticEnabled = true,
    this.darkMode = false,
    this.paperGrain = PaperGrain.warmRag,
    this.colorTheme = StudioColorTheme.mulberryPress,
    this.hasCompletedOnboarding = false,
    this.isLoaded = false,
  });

  StudioPreferencesState copyWith({
    bool? hapticEnabled,
    bool? darkMode,
    PaperGrain? paperGrain,
    StudioColorTheme? colorTheme,
    bool? hasCompletedOnboarding,
    bool? isLoaded,
  }) {
    return StudioPreferencesState(
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      darkMode: darkMode ?? this.darkMode,
      paperGrain: paperGrain ?? this.paperGrain,
      colorTheme: colorTheme ?? this.colorTheme,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  /// Reads persisted values safely from [SharedPreferences].
  static Future<StudioPreferencesState> loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final grainIndex = prefs.getInt(keyPaperGrain);
      final grain = grainIndex != null &&
              grainIndex >= 0 &&
              grainIndex < PaperGrain.values.length
          ? PaperGrain.values[grainIndex]
          : PaperGrain.warmRag;
      return StudioPreferencesState(
        hapticEnabled: prefs.getBool(keyHaptic) ?? true,
        darkMode: prefs.getBool(keyDarkMode) ?? false,
        paperGrain: grain,
        colorTheme: StudioColorTheme.fromId(prefs.getString(keyColorTheme)),
        hasCompletedOnboarding: prefs.getBool(keyOnboardingComplete) ?? false,
        isLoaded: true,
      );
    } catch (e) {
      debugPrint('Failed to load studio preferences: $e');
      return const StudioPreferencesState(isLoaded: true);
    }
  }

  Future<void> triggerHaptic() async {
    if (hapticEnabled) {
      await HapticFeedback.lightImpact();
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudioPreferencesState &&
          hapticEnabled == other.hapticEnabled &&
          darkMode == other.darkMode &&
          paperGrain == other.paperGrain &&
          colorTheme == other.colorTheme &&
          hasCompletedOnboarding == other.hasCompletedOnboarding &&
          isLoaded == other.isLoaded;

  @override
  int get hashCode => Object.hash(
        hapticEnabled,
        darkMode,
        paperGrain,
        colorTheme,
        hasCompletedOnboarding,
        isLoaded,
      );
}

/// Optional seed state injected in [main] or widget tests so the initial frame
/// has synchronous access to persisted preferences.
final initialPreferencesStateProvider = Provider<StudioPreferencesState>(
  (ref) => const StudioPreferencesState(),
);

/// Riverpod [Notifier] managing studio preferences and persisting updates
/// asynchronously to [SharedPreferences].
class StudioPreferencesNotifier extends Notifier<StudioPreferencesState> {
  @override
  StudioPreferencesState build() => ref.watch(initialPreferencesStateProvider);

  Future<void> load() async {
    state = await StudioPreferencesState.loadFromStorage();
  }

  Future<void> setHapticEnabled(bool value) async {
    if (state.hapticEnabled == value) return;
    state = state.copyWith(hapticEnabled: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(StudioPreferencesState.keyHaptic, value);
    } catch (e) {
      debugPrint('Failed to persist haptic preference: $e');
    }
  }

  Future<void> setDarkMode(bool value) async {
    if (state.darkMode == value) return;
    state = state.copyWith(darkMode: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(StudioPreferencesState.keyDarkMode, value);
    } catch (e) {
      debugPrint('Failed to persist dark mode preference: $e');
    }
  }

  Future<void> setPaperGrain(PaperGrain grain) async {
    if (state.paperGrain == grain) return;
    state = state.copyWith(paperGrain: grain);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(StudioPreferencesState.keyPaperGrain, grain.index);
    } catch (e) {
      debugPrint('Failed to persist paper grain preference: $e');
    }
  }

  Future<void> setColorTheme(StudioColorTheme theme) async {
    if (state.colorTheme == theme) return;
    state = state.copyWith(colorTheme: theme);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StudioPreferencesState.keyColorTheme, theme.id);
    } catch (e) {
      debugPrint('Failed to persist color theme preference: $e');
    }
  }

  Future<void> completeOnboarding() async {
    if (!state.hasCompletedOnboarding) {
      state = state.copyWith(hasCompletedOnboarding: true);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(StudioPreferencesState.keyOnboardingComplete, true);
    } catch (e) {
      debugPrint('Failed to persist onboarding preference: $e');
    }
  }

  void triggerHaptic() {
    state.triggerHaptic();
  }
}

final studioPreferencesProvider =
    NotifierProvider<StudioPreferencesNotifier, StudioPreferencesState>(
  StudioPreferencesNotifier.new,
);
