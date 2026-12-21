import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/core/theme/app_theme.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/features/auth/data/firebase_auth_repository.dart';
import 'package:coloring_book_app/features/auth/data/local_auth_repository.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/presentation/providers/studio_providers.dart';
import 'package:coloring_book_app/features/coloring/presentation/shell/main_shell_screen.dart';
import 'package:coloring_book_app/features/onboarding/presentation/splash_screen.dart';
import 'package:coloring_book_app/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthRepository authRepository;
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    authRepository = FirebaseAuthRepository();
  } catch (e) {
    debugPrint('Firebase not configured on host; using local guest auth: $e');
    final localAuth = LocalAuthRepository();
    await localAuth.loadSavedUser();
    authRepository = localAuth;
  }

  final initialPrefs = await StudioPreferencesState.loadFromStorage();

  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
        initialPreferencesStateProvider.overrideWithValue(initialPrefs),
      ],
      child: const ColoringBookApp(),
    ),
  );
}

/// Standalone SVG vector-region coloring book application powered by Riverpod
/// and styled with Dabble's Liquid Glass & Warm Paper craft aesthetic.
class ColoringBookApp extends ConsumerWidget {
  const ColoringBookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Select only the theme & routing slices so changing paperGrain or haptics
    // never triggers a root MaterialApp rebuild.
    final slice = ref.watch(
      studioPreferencesProvider.select(
        (s) => (
          isLoaded: s.isLoaded,
          onboardingDone: s.hasCompletedOnboarding,
          palette: s.colorTheme,
          darkMode: s.darkMode,
        ),
      ),
    );

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeFor(slice.palette, Brightness.light),
      darkTheme: AppTheme.themeFor(slice.palette, Brightness.dark),
      themeMode: slice.darkMode ? ThemeMode.dark : ThemeMode.light,
      home: !slice.isLoaded
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : AnimatedSwitcher(
              duration: DabbleMotion.surfaceEnterDuration,
              child: slice.onboardingDone
                  ? const MainShellScreen(key: ValueKey('main-shell'))
                  : const DabbleSplashScreen(
                      key: ValueKey('onboarding-splash'),
                    ),
            ),
    );
  }
}
