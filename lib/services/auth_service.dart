
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Handles Google authentication and Firebase account management.
/// Compatible with google_sign_in 7.2.0.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  bool _googleInitialized = false;

  /// Currently authenticated Firebase user.
  User? get currentUser => _auth.currentUser;

  /// Listen for login and logout changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Initialize Google Sign-In once.
  Future<void> initializeGoogleSignIn() async {
    if (_googleInitialized) return;

    await _googleSignIn.initialize();

    _googleInitialized = true;
  }

  /// Sign in or register using a Google account.
  Future<UserCredential> signInWithGoogle() async {
    await initializeGoogleSignIn();

    // Open Google's native account selection screen.
    final GoogleSignInAccount googleUser =
        await _googleSignIn.authenticate();

    // Retrieve the Google ID token.
    final GoogleSignInAuthentication googleAuth =
        googleUser.authentication;

    final String? idToken = googleAuth.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw StateError(
        'Google did not provide an ID token. Please try again.',
      );
    }

    // Convert Google identity into a Firebase credential.
    final OAuthCredential credential =
        GoogleAuthProvider.credential(
      idToken: idToken,
    );

    final User? existingUser = _auth.currentUser;

    // Preserve the Firebase UID when upgrading an anonymous account.
    if (existingUser != null && existingUser.isAnonymous) {
      try {
        return await existingUser.linkWithCredential(credential);
      } on FirebaseAuthException catch (error) {
        if (error.code == 'credential-already-in-use' ||
            error.code == 'account-exists-with-different-credential') {
          // This Google identity already belongs to another account.
          // Sign in to that existing account so its cloud backup
          // can be restored by the account backup service.
          return await _auth.signInWithCredential(credential);
        }

        rethrow;
      }
    }

    // First-time users are automatically registered by Firebase.
    // Returning users access their existing Firebase account.
    return await _auth.signInWithCredential(credential);
  }

  /// Sign out from Firebase and Google.
  Future<void> signOut() async {
    await initializeGoogleSignIn();

    await _auth.signOut();
    await _googleSignIn.signOut();
  }
}
