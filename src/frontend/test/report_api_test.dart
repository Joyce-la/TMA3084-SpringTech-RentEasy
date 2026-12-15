import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:src/services/api_client.dart';
import 'package:src/services/report_api.dart';

void main() {
  test(
    'loads all report tables from the authenticated backend endpoint',
    () async {
      final client = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/reports');
          expect(request.headers['Authorization'], 'Bearer test-id-token');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'Vehicle': [
                  {'vehicleId': 1, 'plateNo': 'ABC 123', 'category': 'Compact'},
                ],
                'Rental': <Map<String, Object?>>[],
                'Invoice': <Map<String, Object?>>[],
                'Payment': <Map<String, Object?>>[],
                'Maintenance': <Map<String, Object?>>[],
              },
            }),
            200,
          );
        }),
        baseUrl: 'https://api.example.test',
        idTokenProvider: () async => 'test-id-token',
      );
      addTearDown(client.close);

      final snapshot = await ReportApi(apiClient: client).getSnapshot();

      expect(
        snapshot.keys,
        containsAll(['Vehicle', 'Rental', 'Invoice', 'Payment', 'Maintenance']),
      );
      expect(snapshot['Vehicle']!.single['plateNo'], 'ABC 123');
      expect(snapshot['Rental'], isEmpty);
    },
  );

  test('rejects a backend snapshot with missing source tables', () async {
    final client = ApiClient(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {'Vehicle': <Object?>[]},
          }),
          200,
        ),
      ),
      baseUrl: 'https://api.example.test',
    );
    addTearDown(client.close);

    await expectLater(
      ReportApi(apiClient: client).getSnapshot(),
      throwsA(isA<ApiException>()),
    );
  });
}
