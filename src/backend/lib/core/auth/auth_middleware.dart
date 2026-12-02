import 'package:backend/core/auth/token_verifier.dart';
import 'package:dart_frog/dart_frog.dart';

/// Middleware that verifies Firebase Authentication ID tokens.
Handler authMiddleware(
  Handler handler, {
  TokenVerifier? verifier,
}) {
  return (context) async {
    final authorization = context.request.headers['authorization'];

    if (authorization == null || !authorization.startsWith('Bearer ')) {
      return Response.json(
        statusCode: 401,
        body: {
          'success': false,
          'message': 'Missing or invalid authorization token.',
        },
      );
    }

    final token = authorization.substring(7).trim();

    if (token.isEmpty) {
      return Response.json(
        statusCode: 401,
        body: {
          'success': false,
          'message': 'Missing or invalid authorization token.',
        },
      );
    }

    try {
      final tokenVerifier = verifier ?? FirebaseTokenVerifier();
      final uid = await tokenVerifier.verify(token);

      if (uid == null) {
        return Response.json(
          statusCode: 401,
          body: {
            'success': false,
            'message': 'Invalid or expired authentication token.',
          },
        );
      }

      return await handler(
        context.provide<String>(() => uid),
      );
    } catch (_) {
      return Response.json(
        statusCode: 500,
        body: {
          'success': false,
          'message': 'Authentication service is unavailable.',
        },
      );
    }
  };
}
