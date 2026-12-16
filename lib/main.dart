import 'package:coloring_book_app/core/config/app_config.dart';
import 'package:coloring_book_app/core/theme/app_theme.dart';
import 'package:coloring_book_app/core/theme/dabble_motion.dart';
import 'package:coloring_book_app/features/auth/data/firebase_auth_repository.dart';
import 'package:coloring_book_app/features/auth/data/local_auth_repository.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_artwork_storage_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/local_template_repository.dart';
import 'package:coloring_book_app/features/coloring/data/repositories/studio_preferences.dart';
import 'package:coloring_book_app/features/coloring/domain/repositories/coloring_repositories.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_export_service.dart';
import 'package:coloring_book_app/features/coloring/data/services/platform_share_service.dart';
import 'package:coloring_book_app/features/coloring/presentation/shell/main_shell_screen.dart';
import 'package:coloring_book_app/features/onboarding/presentation/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthRepository authRepository;
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    authRepository = FirebaseAuthRepository();
  } catch (e) {
    debugPrint('Firebase not configured on host; using local guest auth: $e');
    final localAuth = LocalAuthRepository();
    await localAuth.loadSavedUser();
    authRepository = localAuth;
  }

  final preferences = StudioPreferences();
  await preferences.load();

  runApp(
    ColoringBookApp(
      authRepository: authRepository,
      studioPreferences: preferences,
    ),
  );
}

/// Standalone SVG vector-region coloring book application styled with Dabble.
class ColoringBookApp extends StatefulWidget {
  final AuthRepository? authRepository;
  final StudioPreferences? studioPreferences;
  final ArtworkStorageRepository? storageRepository;

  const ColoringBookApp({
    super.key,
    this.authRepository,
    this.studioPreferences,
    this.storageRepository,
  });

  @override
  State<ColoringBookApp> createState() => _ColoringBookAppState();
}

class _ColoringBookAppState extends State<ColoringBookApp> {
  final LocalTemplateRepository _templateRepository = LocalTemplateRepository();
  late final ArtworkStorageRepository _storageRepository;
  final PlatformExportService _exportService = PlatformExportService();
  final PlatformShareService _shareService = PlatformShareService();

  late final StudioPreferences _studioPreferences;
  late final AuthRepository _authRepository;
  bool _ownsPreferences = false;
  bool _ownsLocalAuth = false;

  @override
  void initState() {
    super.initState();
    _storageRepository =
        widget.storageRepository ?? LocalArtworkStorageRepository();
    if (widget.studioPreferences != null) {
      _studioPreferences = widget.studioPreferences!;
    } else {
      _studioPreferences = StudioPreferences();
      _ownsPreferences = true;
      _studioPreferences.load();
    }

    if (widget.authRepository != null) {
      _authRepository = widget.authRepository!;
    } else {
      final localAuth = LocalAuthRepository();
      _authRepository = localAuth;
      _ownsLocalAuth = true;
      localAuth.loadSavedUser();
    }
  }

  @override
  void dispose() {
    if (_ownsPreferences) _studioPreferences.dispose();
    if (_ownsLocalAuth && _authRepository is LocalAuthRepository) {
      _authRepository.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _studioPreferences,
      builder: (context, _) {
        final palette = _studioPreferences.colorTheme;
        final isReady = _studioPreferences.isLoaded;

        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.themeFor(palette, Brightness.light),
          darkTheme: AppTheme.themeFor(palette, Brightness.dark),
          themeMode:
              _studioPreferences.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: !isReady
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : AnimatedSwitcher(
                  duration: DabbleMotion.surfaceEnterDuration,
                  child: _studioPreferences.hasCompletedOnboarding
                      ? MainShellScreen(
                          key: const ValueKey('main-shell'),
                          templateRepository: _templateRepository,
                          storageRepository: _storageRepository,
                          exportService: _exportService,
                          shareService: _shareService,
                          studioPreferences: _studioPreferences,
                          authRepository: _authRepository,
                        )
                      : DabbleSplashScreen(
                          key: const ValueKey('onboarding-splash'),
                          studioPreferences: _studioPreferences,
                          authRepository: _authRepository,
                          onOnboardingComplete: () => setState(() {}),
                        ),
                ),
        );
      },
    );
  }
}
