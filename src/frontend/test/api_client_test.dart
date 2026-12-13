import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:src/services/api_client.dart';

void main() {
  test('uses the shared base URL and adds the current bearer token', () async {
    final client = ApiClient(
      baseUrl: 'http://api.test/',
      idTokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        expect(request.url.toString(), 'http://api.test/example');
        expect(request.headers['authorization'], 'Bearer test-token');
        expect(request.headers['accept'], 'application/json');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'ready': true},
          }),
          200,
        );
      }),
    );
    addTearDown(client.close);

    expect(await client.get('/example'), {'ready': true});
  });

  test('preserves backend error messages and status codes', () async {
    final client = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'success': false, 'message': 'Payment conflict.'}),
          409,
        ),
      ),
    );
    addTearDown(client.close);

    await expectLater(
      client.get('/example'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.message, 'message', 'Payment conflict.')
            .having((error) => error.statusCode, 'statusCode', 409),
      ),
    );
  });
}
