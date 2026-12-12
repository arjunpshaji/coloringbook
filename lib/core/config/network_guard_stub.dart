/// Web/non-IO stub for DNS destination validation (browser enforces CORS/TLS).
class NetworkGuard {
  NetworkGuard._();

  static Future<bool> isPublicDestination(String host) async => true;
}
