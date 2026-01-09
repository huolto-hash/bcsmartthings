import 'package:firebase_auth/firebase_auth.dart';

/// Firebase Auth -palvelu.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Nykyinen kirjautunut käyttäjä.
  User? get currentUser => _auth.currentUser;

  /// Auth-tilan muutokset streaminä.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Kirjaa sisään sähköpostilla ja salasanalla.
  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Kirjaa käyttäjän ulos.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Lähetä salasanan resetointi sähköposti.
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }
}
