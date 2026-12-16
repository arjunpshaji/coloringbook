import 'package:coloring_book_app/features/auth/domain/models/studio_user.dart';

/// User-facing exception surfaced by [AuthRepository] operations.
class StudioAuthException implements Exception {
  final String message;

  const StudioAuthException(this.message);

  @override
  String toString() => message;
}

/// Abstract authentication contract decoupling UI & tests from Firebase SDK.
abstract class AuthRepository {
  Stream<StudioUser?> get authStateChanges;
  StudioUser? get currentUser;

  Future<StudioUser> signInWithEmail(String email, String password);
  Future<StudioUser> signUpWithEmail(String name, String email, String password);
  Future<StudioUser> signInAsGuest();
  Future<void> signOut();
}
