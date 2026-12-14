import 'package:coloring_book_app/core/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

/// Persisted studio preferences backed by [SharedPreferences].
class StudioPreferences extends ChangeNotifier {
  static const String _keyHaptic = 'dabble_haptic_feedback';
  static const String _keyDarkMode = 'dabble_dark_mode';
  static const String _keyPaperGrain = 'dabble_paper_grain';

  bool _hapticEnabled = true;
  bool _darkMode = false;
  PaperGrain _paperGrain = PaperGrain.warmRag;

  bool get hapticEnabled => _hapticEnabled;
  bool get darkMode => _darkMode;
  PaperGrain get paperGrain => _paperGrain;

  /// Loads saved preferences safely; falls back to defaults if unavailable.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _hapticEnabled = prefs.getBool(_keyHaptic) ?? true;
      _darkMode = prefs.getBool(_keyDarkMode) ?? false;
      final grainIndex = prefs.getInt(_keyPaperGrain);
      if (grainIndex != null &&
          grainIndex >= 0 &&
          grainIndex < PaperGrain.values.length) {
        _paperGrain = PaperGrain.values[grainIndex];
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load studio preferences: $e');
    }
  }

  Future<void> setHapticEnabled(bool value) async {
    if (_hapticEnabled == value) return;
    _hapticEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHaptic, value);
    } catch (e) {
      debugPrint('Failed to persist haptic preference: $e');
    }
  }

  Future<void> setDarkMode(bool value) async {
    if (_darkMode == value) return;
    _darkMode = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyDarkMode, value);
    } catch (e) {
      debugPrint('Failed to persist dark mode preference: $e');
    }
  }

  Future<void> setPaperGrain(PaperGrain grain) async {
    if (_paperGrain == grain) return;
    _paperGrain = grain;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyPaperGrain, grain.index);
    } catch (e) {
      debugPrint('Failed to persist paper grain preference: $e');
    }
  }

  /// Triggers subtle tactile feedback when enabled.
  void triggerHaptic() {
    if (_hapticEnabled) {
      HapticFeedback.lightImpact();
    }
  }
}
