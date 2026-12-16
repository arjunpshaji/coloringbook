import 'package:coloring_book_app/features/auth/domain/models/studio_user.dart';
import 'package:coloring_book_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Firebase Authentication implementation supporting Email/Password and
/// Anonymous Guest sessions on the Spark free tier.
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;

  FirebaseAuthRepository({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  StudioUser? _mapUser(User? user) {
    if (user == null) return null;
    final name = user.displayName?.trim();
    final email = user.email?.trim();
    return StudioUser(
      uid: user.uid,
      displayName: (name != null && name.isNotEmpty)
          ? name
          : (email != null && email.contains('@')
              ? email.split('@').first
              : 'Guest Artist'),
      email: email,
      isGuest: user.isAnonymous,
    );
  }

  @override
  Stream<StudioUser?> get authStateChanges =>
      _auth.authStateChanges().map(_mapUser);

  @override
  StudioUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<StudioUser> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _mapUser(credential.user);
      if (mapped == null) {
        throw const StudioAuthException('Could not retrieve account details.');
      }
      return mapped;
    } on FirebaseAuthException catch (e) {
      throw StudioAuthException(_friendlyError(e));
    }
  }

  @override
  Future<StudioUser> signUpWithEmail(
    String name,
    String email,
    String password,
  ) async {
    try {
      final existing = _auth.currentUser;
      UserCredential credential;
      final cleanEmail = email.trim();
      final cleanName = name.trim();

      if (existing != null && existing.isAnonymous) {
        // Upgrade an existing guest session so local data maps cleanly to UID.
        credential = await existing.linkWithCredential(
          EmailAuthProvider.credential(
            email: cleanEmail,
            password: password,
          ),
        );
      } else {
        credential = await _auth.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
      }

      if (cleanName.isNotEmpty && credential.user != null) {
        await credential.user!.updateDisplayName(cleanName);
        await credential.user!.reload();
      }
      final mapped = _mapUser(_auth.currentUser ?? credential.user);
      if (mapped == null) {
        throw const StudioAuthException('Account created, please sign in.');
      }
      return mapped;
    } on FirebaseAuthException catch (e) {
      throw StudioAuthException(_friendlyError(e));
    }
  }

  @override
  Future<StudioUser> signInAsGuest() async {
    try {
      final existing = _auth.currentUser;
      if (existing != null) {
        return _mapUser(existing)!;
      }
      final credential = await _auth.signInAnonymously();
      return _mapUser(credential.user) ??
          const StudioUser(
            uid: 'guest',
            displayName: 'Guest Artist',
            isGuest: true,
          );
    } on FirebaseAuthException catch (e) {
      throw StudioAuthException(_friendlyError(e));
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _friendlyError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Incorrect email or password.',
      'invalid-email' => 'Enter a valid email address.',
      'email-already-in-use' ||
      'credential-already-in-use' =>
        'An account with this email already exists.',
      'weak-password' => 'Choose a password with at least 6 characters.',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'Network unavailable. Check your connection or continue as guest.',
      'operation-not-allowed' =>
        'This sign-in method is not enabled in Firebase Console yet.',
      _ => e.message ?? 'Authentication failed. Please try again.',
    };
  }
}
