import 'dart:io';

import 'package:backend/core/auth/auth_middleware.dart';
import 'package:backend/core/auth/token_verifier.dart';
import 'package:backend/core/config.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockRequestContext extends Mock implements RequestContext {}

class _FakeTokenVerifier implements TokenVerifier {
  _FakeTokenVerifier(this.result);

  final String? result;

  @override
  Future<String?> verify(String token) async => result;
}

void main() {
  setUpAll(() {
    registerFallbackValue(() => const AuthUser('fallback'));
  });

  group('Authentication Bypass Configuration', () {
    test('allows bypass in development when enabled', () {
      expect(
        AppConfig.shouldSkipAuth(
          appEnv: 'development',
          skipAuth: 'true',
        ),
        isTrue,
      );
    });

    test('does not allow bypass in production', () {
      expect(
        AppConfig.shouldSkipAuth(
          appEnv: 'production',
          skipAuth: 'true',
        ),
        isFalse,
      );
    });

    test('does not allow bypass when disabled', () {
      expect(
        AppConfig.shouldSkipAuth(
          appEnv: 'development',
          skipAuth: 'false',
        ),
        isFalse,
      );
    });
  });

  group('Authentication Middleware', () {
    test('returns 401 when authorization header is missing', () async {
      final context = _MockRequestContext();

      when(() => context.request).thenReturn(
        Request.get(
          Uri.parse('http://localhost/test'),
        ),
      );

      final middleware = authMiddleware(
        (_) async => Response(),
        verifier: _FakeTokenVerifier('test-user'),
        skipAuth: false,
      );

      final response = await middleware(context);

      expect(response.statusCode, equals(HttpStatus.unauthorized));
    });

    test('returns 401 when token is invalid', () async {
      final context = _MockRequestContext();

      when(() => context.request).thenReturn(
        Request.get(
          Uri.parse('http://localhost/test'),
          headers: {
            'authorization': 'Bearer invalid-token',
          },
        ),
      );

      final middleware = authMiddleware(
        (_) async => Response(),
        verifier: _FakeTokenVerifier(null),
        skipAuth: false,
      );

      final response = await middleware(context);

      expect(response.statusCode, equals(HttpStatus.unauthorized));
    });

    test('allows request when token is valid', () async {
      final context = _MockRequestContext();

      when(() => context.request).thenReturn(
        Request.get(
          Uri.parse('http://localhost/test'),
          headers: {
            'authorization': 'Bearer valid-token',
          },
        ),
      );

      when(() => context.provide<AuthUser>(any())).thenReturn(context);

      final middleware = authMiddleware(
        (_) async => Response(),
        verifier: _FakeTokenVerifier('test-user'),
        skipAuth: false,
      );

      final response = await middleware(context);

      expect(response.statusCode, equals(HttpStatus.ok));
    });
  });
}
