import 'dart:io';

import 'package:backend/core/auth/token_verifier.dart';
import 'package:backend/core/config.dart';
import 'package:dart_frog/dart_frog.dart';

/// The signed-in user. Provided by [authMiddleware] and read in routes with
/// `context.read<AuthUser>()`.
///
/// A dedicated type is used instead of a bare String so it cannot clash with
/// other String values provided by other middleware.
class AuthUser {
  /// Creates a user with the Firebase [uid].
  const AuthUser(this.uid);

  /// Firebase user id.
  final String uid;
}

// Created on first use and then reused, so the Google certificates that
// FirebaseTokenVerifier downloads stay cached between requests.
final TokenVerifier _defaultVerifier = FirebaseTokenVerifier();

Response _unauthorized(String message) => Response.json(
  statusCode: 401,
  body: {'success': false, 'message': message},
);

/// Middleware that verifies Firebase Authentication ID tokens.
///
/// Pass [verifier] in tests to avoid contacting Firebase.
Handler authMiddleware(
  Handler handler, {
  TokenVerifier? verifier,
  bool? skipAuth,
}) {
  return (context) async {
    // Local development only; AppConfig ignores SKIP_AUTH when hosted.
    if (skipAuth ?? AppConfig.skipAuth) {
      return handler(
        context.provide<AuthUser>(() => const AuthUser('dev-user')),
      );
    }

    final authorization = context.request.headers['authorization'];

    if (authorization == null || !authorization.startsWith('Bearer ')) {
      return _unauthorized('Missing or invalid authorization token.');
    }

    final token = authorization.substring(7).trim();
    if (token.isEmpty) {
      return _unauthorized('Missing or invalid authorization token.');
    }

    final String? uid;
    try {
      uid = await (verifier ?? _defaultVerifier).verify(token);
    } catch (error) {
      // For example the certificates could not be downloaded. The token
      // itself is never logged.
      stderr.writeln('Token verification failed: $error');
      return Response.json(
        statusCode: 503,
        body: {
          'success': false,
          'message': 'Authentication service is unavailable.',
        },
      );
    }

    if (uid == null) {
      return _unauthorized('Invalid or expired authentication token.');
    }

    final authenticatedUid = uid;

    return handler(
      context.provide<AuthUser>(() => AuthUser(authenticatedUid)),
    );
  };
}
