import '../models/auth_session.dart';

abstract interface class AuthSessionGateway {
  bool get isDebugFixture;

  Future<AuthSession> loadSavedSession();

  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  });

  Future<AuthSession> refreshIdToken();

  Future<AuthSession> markSessionExpired({String? messageVi});

  Future<void> signOut();
}

abstract interface class GoogleAuthCapableGateway {
  Future<AuthSession> signInWithGoogleIdToken({
    required String idToken,
    String? alias,
  });
}
