import 'dart:io';

import 'package:coloring_book_app/core/config/app_config.dart';

/// IO implementation that resolves DNS and blocks loopback, link-local,
/// multicast, and private IPv4/IPv6 endpoints (DNS rebinding / SSRF defense).
class NetworkGuard {
  NetworkGuard._();

  static Future<bool> isPublicDestination(String host) async {
    try {
      final addresses = await InternetAddress.lookup(host);
      if (addresses.isEmpty) return false;
      for (final addr in addresses) {
        if (addr.isLoopback || addr.isLinkLocal || addr.isMulticast) {
          return false;
        }
        if (AppConfig.isDisallowedIpLiteral(addr.address)) {
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
