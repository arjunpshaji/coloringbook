/// Immutable authenticated or guest user profile for Dabble Studio.
class StudioUser {
  final String uid;
  final String displayName;
  final String? email;
  final bool isGuest;

  const StudioUser({
    required this.uid,
    required this.displayName,
    this.email,
    required this.isGuest,
  });

  String get initial {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return 'D';
    return trimmed[0].toUpperCase();
  }
}
