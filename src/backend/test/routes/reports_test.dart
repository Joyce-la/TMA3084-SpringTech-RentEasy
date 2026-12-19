import 'dart:io';

import 'package:backend/features/reports/report_repository.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../routes/reports/index.dart' as reports_route;

class _MockRequestContext extends Mock implements RequestContext {}

class _MockRequest extends Mock implements Request {}

class _MockReportRepository extends Mock implements ReportRepository {}

void main() {
  late _MockRequestContext context;
  late _MockRequest request;
  late _MockReportRepository repository;

  setUp(() {
    context = _MockRequestContext();
    request = _MockRequest();
    repository = _MockReportRepository();
    when(() => context.request).thenReturn(request);
    when(() => context.read<ReportRepository>()).thenReturn(repository);
  });

  group('Reports route', () {
    test(
      'returns the live source tables in the standard response envelope',
      () async {
        final reportData = <String, Object?>{
          'Vehicle': [
            {'vehicleId': 1, 'plateNo': 'ABC 123', 'category': 'Compact'},
          ],
          'Rental': <Map<String, Object?>>[],
          'Invoice': <Map<String, Object?>>[],
          'Payment': <Map<String, Object?>>[],
          'Maintenance': <Map<String, Object?>>[],
        };
        when(() => request.method).thenReturn(HttpMethod.get);
        when(() => repository.snapshot()).thenAnswer((_) async => reportData);

        final response = await reports_route.onRequest(context);

        expect(response.statusCode, HttpStatus.ok);
        expect(await response.json(), {'success': true, 'data': reportData});
        verify(() => repository.snapshot()).called(1);
      },
    );

    test(
      'rejects methods other than GET without reading the database',
      () async {
        when(() => request.method).thenReturn(HttpMethod.post);

        final response = await reports_route.onRequest(context);

        expect(response.statusCode, HttpStatus.methodNotAllowed);
        expect(response.headers['Allow'], 'GET');
        expect(
          await response.json(),
          {'success': false, 'message': 'Method not allowed.'},
        );
        verifyNever(() => repository.snapshot());
      },
    );

    test(
      'returns a safe error response when the database read fails',
      () async {
        when(() => request.method).thenReturn(HttpMethod.get);
        when(
          () => repository.snapshot(),
        ).thenThrow(StateError('database down'));

        final response = await reports_route.onRequest(context);

        expect(response.statusCode, HttpStatus.internalServerError);
        expect(
          await response.json(),
          {
            'success': false,
            'message': 'Unable to retrieve report data.',
          },
        );
      },
    );
  });
}
