// ignore_for_file: one_member_abstracts
import 'package:backend/core/auth/firebase_admin.dart';
import 'package:firebase_admin_sdk/auth.dart';

/// Defines the contract for verifying user authentication tokens.
abstract interface class TokenVerifier {
  /// Verifies an ID token and returns the user's UID.
  ///
  /// Returns null when the token is invalid.
  Future<String?> verify(String token);
}

/// A development verifier for local testing only.
///
/// This verifier must never be used in production.
class DevTokenVerifier implements TokenVerifier {
  /// Creates a development token verifier.
  const DevTokenVerifier();

  @override
  Future<String?> verify(String token) async {
    if (token.isEmpty || token != 'dev-token') {
      return null;
    }

    return 'dev-user';
  }
}

/// Verifies Firebase Authentication ID tokens.

/// Verifies Firebase Authentication ID tokens.
class FirebaseTokenVerifier implements TokenVerifier {
  /// Creates a verifier using the initialized Firebase Admin app.
  FirebaseTokenVerifier() : _auth = FirebaseAdmin.app.auth();

  final Auth _auth;

  @override
  Future<String?> verify(String token) async {
    if (token.isEmpty) {
      return null;
    }

    try {
      final decodedToken = await _auth.verifyIdToken(
        token,
        checkRevoked: true,
      );

      return decodedToken.uid;
    } on FirebaseAuthAdminException catch (error) {
      if (error.errorCode == AuthClientErrorCode.invalidIdToken ||
          error.errorCode == AuthClientErrorCode.idTokenExpired ||
          error.errorCode == AuthClientErrorCode.idTokenRevoked) {
        return null;
      }

      rethrow;
    }
  }
}
