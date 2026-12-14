import 'dart:collection';

/// Validated, bounds-clamped application configuration loaded from compile-time
/// `--dart-define` / `--dart-define-from-file=.env` variables with safe defaults.
class AppConfig {
  AppConfig._();

  // ---- Raw compile-time environment values ----
  static const String _envAppName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Color Studio',
  );
  static const String _envWatermarkText = String.fromEnvironment(
    'WATERMARK_TEXT',
    defaultValue: 'Coloured with Color Studio',
  );
  static const String _envArtworkStorageDir = String.fromEnvironment(
    'ARTWORK_STORAGE_DIR',
    defaultValue: 'coloring_artworks',
  );
  static const String _envAllowedSvgHosts = String.fromEnvironment(
    'ALLOWED_SVG_HOSTS',
    defaultValue: '',
  );
  static const String _envAllowUnlistedSvgHosts = String.fromEnvironment(
    'ALLOW_UNLISTED_SVG_HOSTS',
    defaultValue: 'false',
  );
  static const int _envMaxSvgBytes = int.fromEnvironment(
    'MAX_SVG_BYTES',
    defaultValue: 2 * 1024 * 1024,
  );
  static const int _envMaxSvgShapes = int.fromEnvironment(
    'MAX_SVG_SHAPES',
    defaultValue: 2000,
  );
  static const int _envNetworkTimeoutSeconds = int.fromEnvironment(
    'NETWORK_TIMEOUT_SECONDS',
    defaultValue: 15,
  );
  static const int _envSvgCacheStaleDays = int.fromEnvironment(
    'SVG_CACHE_STALE_DAYS',
    defaultValue: 30,
  );
  static const int _envSvgCacheMaxObjects = int.fromEnvironment(
    'SVG_CACHE_MAX_OBJECTS',
    defaultValue: 60,
  );
  static const String _envCanvasMaxZoom = String.fromEnvironment(
    'CANVAS_MAX_ZOOM',
    defaultValue: '4.0',
  );
  static const String _envExportSize = String.fromEnvironment(
    'EXPORT_SIZE',
    defaultValue: '1024.0',
  );
  static const String _envExportPixelRatio = String.fromEnvironment(
    'EXPORT_PIXEL_RATIO',
    defaultValue: '2.0',
  );
  static const int _envUndoHistoryLimit = int.fromEnvironment(
    'UNDO_HISTORY_LIMIT',
    defaultValue: 50,
  );

  /// Must match the MethodChannel registered in Android `MainActivity.kt`.
  static const String shareChannelName = 'com.coloringbook.app/share';

  static final AppConfigValues current = AppConfigValues.fromMap({
    'APP_NAME': _envAppName,
    'WATERMARK_TEXT': _envWatermarkText,
    'ARTWORK_STORAGE_DIR': _envArtworkStorageDir,
    'ALLOWED_SVG_HOSTS': _envAllowedSvgHosts,
    'ALLOW_UNLISTED_SVG_HOSTS': _envAllowUnlistedSvgHosts,
    'MAX_SVG_BYTES': _envMaxSvgBytes.toString(),
    'MAX_SVG_SHAPES': _envMaxSvgShapes.toString(),
    'NETWORK_TIMEOUT_SECONDS': _envNetworkTimeoutSeconds.toString(),
    'SVG_CACHE_STALE_DAYS': _envSvgCacheStaleDays.toString(),
    'SVG_CACHE_MAX_OBJECTS': _envSvgCacheMaxObjects.toString(),
    'CANVAS_MAX_ZOOM': _envCanvasMaxZoom,
    'EXPORT_SIZE': _envExportSize,
    'EXPORT_PIXEL_RATIO': _envExportPixelRatio,
    'UNDO_HISTORY_LIMIT': _envUndoHistoryLimit.toString(),
  });

  static String get appName => current.appName;
  static String get watermarkText => current.watermarkText;
  static String get artworkStorageDir => current.artworkStorageDir;
  static Set<String> get allowedSvgHosts => current.allowedSvgHosts;
  static bool get allowUnlistedSvgHosts => current.allowUnlistedSvgHosts;
  static int get maxSvgBytes => current.maxSvgBytes;
  static int get maxSvgShapes => current.maxSvgShapes;
  static int get networkTimeoutSeconds => current.networkTimeoutSeconds;
  static int get svgCacheStaleDays => current.svgCacheStaleDays;
  static int get svgCacheMaxObjects => current.svgCacheMaxObjects;
  static double get canvasMaxZoom => current.canvasMaxZoom;
  static double get exportSize => current.exportSize;
  static double get exportPixelRatio => current.exportPixelRatio;
  static int get undoHistoryLimit => current.undoHistoryLimit;

  /// Parses `.env` text into an unmodifiable key-value map.
  ///
  /// Ignores blank lines, `#` comments, invalid keys, and dangerous runtime keys.
  static Map<String, String> parseDotEnv(String content) {
    final result = <String, String>{};
    final validKey = RegExp(r'^[A-Z_][A-Z0-9_]*$');
    for (final rawLine in content.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final normalized =
          line.startsWith('export ') ? line.substring(7).trim() : line;
      final eq = normalized.indexOf('=');
      if (eq <= 0) continue;
      final key = normalized.substring(0, eq).trim();
      if (!validKey.hasMatch(key)) continue;

      var val = normalized.substring(eq + 1).trim();
      if ((val.startsWith('"') && val.endsWith('"') && val.length >= 2) ||
          (val.startsWith("'") && val.endsWith("'") && val.length >= 2)) {
        val = val.substring(1, val.length - 1);
      } else {
        final commentIdx = val.indexOf(' #');
        if (commentIdx >= 0) {
          val = val.substring(0, commentIdx).trim();
        }
      }
      result[key] = val;
    }
    return UnmodifiableMapView(result);
  }

  /// Sanitizes an untrusted identifier or file stem to safe `[a-zA-Z0-9_-]` characters.
  static String sanitizeIdentifier(
    String raw, {
    String fallback = 'artwork',
    int maxLength = 96,
  }) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (cleaned.isEmpty) return fallback;
    if (cleaned.length <= maxLength) return cleaned;
    return cleaned.substring(0, maxLength);
  }

  /// Validates a remote SVG URL for HTTPS, non-private host, and host allowlist.
  ///
  /// Returns the normalized [Uri] when valid, or `null` if blocked.
  static Uri? validateRemoteSvgUri(
    String source, {
    Set<String>? allowedHostsOverride,
    bool? allowUnlistedOverride,
  }) {
    final trimmed = source.trim();
    if (trimmed.isEmpty || trimmed.length > 2048) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return null;
    if (uri.scheme.toLowerCase() != 'https') return null;
    if (uri.userInfo.isNotEmpty) return null;

    final host = uri.host.trim().toLowerCase();
    if (host.isEmpty || _isDisallowedHost(host)) return null;

    final allowedHosts = allowedHostsOverride ?? allowedSvgHosts;
    final allowUnlisted = allowUnlistedOverride ?? allowUnlistedSvgHosts;

    if (allowedHosts.isNotEmpty) {
      final matches = allowedHosts.any(
        (allowed) => host == allowed || (allowed.startsWith('.') && host.endsWith(allowed)),
      );
      if (!matches) return null;
    } else if (!allowUnlisted) {
      return null;
    }

    return uri;
  }

  /// Returns `true` if [address] is a loopback, link-local, unspecified,
  /// or private IPv4/IPv6 literal.
  static bool isDisallowedIpLiteral(String address) {
    final host = address.trim().toLowerCase();
    // Reject IPv4 literals in loopback, link-local, unspecified, or RFC1918 ranges.
    final ipv4Match = RegExp(r'^(\d+)\.(\d+)\.(\d+)\.(\d+)$').firstMatch(host);
    if (ipv4Match != null) {
      final a = int.tryParse(ipv4Match.group(1)!) ?? -1;
      final b = int.tryParse(ipv4Match.group(2)!) ?? -1;
      final c = int.tryParse(ipv4Match.group(3)!) ?? -1;
      final d = int.tryParse(ipv4Match.group(4)!) ?? -1;
      if (a < 0 || a > 255 || b < 0 || b > 255 || c < 0 || c > 255 || d < 0 || d > 255) {
        return true;
      }
      if (a == 0 || a == 10 || a == 127) return true;
      if (a == 169 && b == 254) return true;
      if (a == 172 && b >= 16 && b <= 31) return true;
      if (a == 192 && b == 168) return true;
      if (a >= 224) return true; // Multicast / reserved
      return false;
    }

    // Reject IPv6 private/link-local/loopback/IPv4-mapped literals.
    if (host.contains(':')) {
      final clean = host.replaceAll(RegExp(r'[\[\]]'), '');
      if (clean == '::' ||
          clean == '::1' ||
          clean.startsWith('fe80:') ||
          clean.startsWith('fc') ||
          clean.startsWith('fd') ||
          clean.startsWith('ff') ||
          clean.startsWith('::ffff:')) {
        return true;
      }
    }
    return false;
  }

  static bool _isDisallowedHost(String host) {
    if (host == 'localhost' ||
        host == '::1' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        host.endsWith('.internal')) {
      return true;
    }
    return isDisallowedIpLiteral(host);
  }
}

/// Immutable parsed configuration snapshot with bounded values.
class AppConfigValues {
  final String appName;
  final String watermarkText;
  final String artworkStorageDir;
  final Set<String> allowedSvgHosts;
  final bool allowUnlistedSvgHosts;
  final int maxSvgBytes;
  final int maxSvgShapes;
  final int networkTimeoutSeconds;
  final int svgCacheStaleDays;
  final int svgCacheMaxObjects;
  final double canvasMaxZoom;
  final double exportSize;
  final double exportPixelRatio;
  final int undoHistoryLimit;

  const AppConfigValues({
    required this.appName,
    required this.watermarkText,
    required this.artworkStorageDir,
    required this.allowedSvgHosts,
    required this.allowUnlistedSvgHosts,
    required this.maxSvgBytes,
    required this.maxSvgShapes,
    required this.networkTimeoutSeconds,
    required this.svgCacheStaleDays,
    required this.svgCacheMaxObjects,
    required this.canvasMaxZoom,
    required this.exportSize,
    required this.exportPixelRatio,
    required this.undoHistoryLimit,
  });

  factory AppConfigValues.fromMap(Map<String, String> env) {
    String nonEmpty(String key, String fallback) {
      final v = env[key]?.trim();
      return (v == null || v.isEmpty) ? fallback : v;
    }

    int parseInt(String key, int fallback, int minVal, int maxVal) {
      final parsed = int.tryParse(env[key]?.trim() ?? '');
      return (parsed ?? fallback).clamp(minVal, maxVal);
    }

    double parseDouble(String key, double fallback, double minVal, double maxVal) {
      final parsed = double.tryParse(env[key]?.trim() ?? '');
      if (parsed == null || !parsed.isFinite) return fallback;
      return parsed.clamp(minVal, maxVal);
    }

    bool parseBool(String key, bool fallback) {
      final raw = env[key]?.trim().toLowerCase();
      if (raw == 'true' || raw == '1' || raw == 'yes') return true;
      if (raw == 'false' || raw == '0' || raw == 'no') return false;
      return fallback;
    }

    final hostsRaw = env['ALLOWED_SVG_HOSTS'] ?? '';
    final hosts = UnmodifiableSetView(
      hostsRaw
          .split(',')
          .map((h) => h.trim().toLowerCase())
          .where((h) => h.isNotEmpty)
          .toSet(),
    );

    return AppConfigValues(
      appName: nonEmpty('APP_NAME', 'Color Studio'),
      watermarkText: nonEmpty('WATERMARK_TEXT', 'Coloured with Color Studio'),
      artworkStorageDir: AppConfig.sanitizeIdentifier(
        nonEmpty('ARTWORK_STORAGE_DIR', 'coloring_artworks'),
        fallback: 'coloring_artworks',
        maxLength: 64,
      ),
      allowedSvgHosts: hosts,
      allowUnlistedSvgHosts: parseBool('ALLOW_UNLISTED_SVG_HOSTS', false),
      maxSvgBytes: parseInt('MAX_SVG_BYTES', 2 * 1024 * 1024, 65536, 10 * 1024 * 1024),
      maxSvgShapes: parseInt('MAX_SVG_SHAPES', 2000, 100, 10000),
      networkTimeoutSeconds: parseInt('NETWORK_TIMEOUT_SECONDS', 15, 3, 60),
      svgCacheStaleDays: parseInt('SVG_CACHE_STALE_DAYS', 30, 1, 365),
      svgCacheMaxObjects: parseInt('SVG_CACHE_MAX_OBJECTS', 60, 5, 500),
      canvasMaxZoom: parseDouble('CANVAS_MAX_ZOOM', 4.0, 1.5, 10.0),
      exportSize: parseDouble('EXPORT_SIZE', 1024.0, 256.0, 2048.0),
      exportPixelRatio: parseDouble('EXPORT_PIXEL_RATIO', 2.0, 1.0, 4.0),
      undoHistoryLimit: parseInt('UNDO_HISTORY_LIMIT', 50, 10, 200),
    );
  }
}
