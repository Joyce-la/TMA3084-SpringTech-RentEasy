import 'dart:io';

import 'package:backend/database/db_version_checker.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../routes/index.dart' as route;

class _MockRequestContext extends Mock implements RequestContext {}

void main() {
  group('GET /', () {
    test('returns 200 when database is reachable', () async {
      final context = _MockRequestContext();
      when(
        () => context.read<DbVersionChecker>(),
      ).thenReturn(DbVersionChecker(() async => '8.0.0'));

      final response = await route.onRequest(context);

      expect(response.statusCode, equals(HttpStatus.ok));
      expect(
        await response.json(),
        containsPair('mysql_version', '8.0.0'),
      );
    });

    test('returns 500 when database is unreachable', () async {
      final context = _MockRequestContext();
      when(() => context.read<DbVersionChecker>()).thenReturn(
        DbVersionChecker(() async => throw Exception('connection refused')),
      );
      final response = await route.onRequest(context);

      expect(response.statusCode, equals(HttpStatus.internalServerError));
    });
  });
}
