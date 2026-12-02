// ignore_for_file: one_member_abstracts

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
