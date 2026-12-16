import 'dart:async';

import 'package:coloring_book_app/features/auth/domain/models/studio_user.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local offline-first [AuthRepository] used automatically when Firebase has
/// not been configured for the target platform yet or inside widget tests.
class LocalAuthRepository implements AuthRepository {
  static const String _keyUid = 'dabble_local_uid';
  static const String _keyName = 'dabble_local_name';
  static const String _keyEmail = 'dabble_local_email';
  static const String _keyIsGuest = 'dabble_local_guest';

  final StreamController<StudioUser?> _controller =
      StreamController<StudioUser?>.broadcast();
  StudioUser? _current;

  LocalAuthRepository({StudioUser? initialUser}) : _current = initialUser;

  /// Restores any cached local/guest profile from [SharedPreferences].
  Future<void> loadSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString(_keyUid);
    if (uid == null || uid.isEmpty) return;
    _current = StudioUser(
      uid: uid,
      displayName: prefs.getString(_keyName) ?? 'Guest Artist',
      email: prefs.getString(_keyEmail),
      isGuest: prefs.getBool(_keyIsGuest) ?? true,
    );
    _controller.add(_current);
  }

  @override
  Stream<StudioUser?> get authStateChanges => _controller.stream;

  @override
  StudioUser? get currentUser => _current;

  Future<StudioUser> _persist(StudioUser user) async {
    _current = user;
    _controller.add(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUid, user.uid);
    await prefs.setString(_keyName, user.displayName);
    if (user.email != null) {
      await prefs.setString(_keyEmail, user.email!);
    } else {
      await prefs.remove(_keyEmail);
    }
    await prefs.setBool(_keyIsGuest, user.isGuest);
    return user;
  }

  @override
  Future<StudioUser> signInWithEmail(String email, String password) async {
    final trimmed = email.trim();
    if (!trimmed.contains('@') || password.length < 6) {
      throw const StudioAuthException(
        'Enter a valid email and at least 6 characters.',
      );
    }
    return _persist(
      StudioUser(
        uid: 'local_${trimmed.hashCode.abs()}',
        displayName: trimmed.split('@').first,
        email: trimmed,
        isGuest: false,
      ),
    );
  }

  @override
  Future<StudioUser> signUpWithEmail(
    String name,
    String email,
    String password,
  ) async {
    final trimmedEmail = email.trim();
    final trimmedName = name.trim();
    if (!trimmedEmail.contains('@') || password.length < 6) {
      throw const StudioAuthException(
        'Enter a valid email and a password of at least 6 characters.',
      );
    }
    return _persist(
      StudioUser(
        uid: 'local_${trimmedEmail.hashCode.abs()}',
        displayName: trimmedName.isNotEmpty
            ? trimmedName
            : trimmedEmail.split('@').first,
        email: trimmedEmail,
        isGuest: false,
      ),
    );
  }

  @override
  Future<StudioUser> signInAsGuest() async {
    if (_current != null) return _current!;
    return _persist(
      const StudioUser(
        uid: 'guest_local',
        displayName: 'Guest Artist',
        isGuest: true,
      ),
    );
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUid);
    await prefs.remove(_keyName);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyIsGuest);
  }

  void dispose() {
    _controller.close();
  }
}
