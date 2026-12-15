import 'dart:convert';

import 'package:backend/features/ai_assistant/gemini_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// A Gemini-style success body containing [text].
String _answer(String text) => jsonEncode({
  'candidates': [
    {
      'content': {
        'parts': [
          {'text': text},
        ],
      },
    },
  ],
});

/// A client whose every request gets the same response.
GeminiClient _clientReturning(int status, [String body = '']) {
  return GeminiClient(
    apiKey: 'test-key',
    model: 'test-model',
    client: MockClient((_) async => http.Response(body, status)),
  );
}

/// Matches an [AiBackendException] that carries [status].
Matcher _throwsStatus(int status) => throwsA(
  isA<AiBackendException>().having((e) => e.statusCode, 'statusCode', status),
);

Future<String> _ask(GeminiClient client) {
  return client.generateReply(message: 'Hello', vehicleContext: '[]');
}

void main() {
  group('GeminiClient', () {
    test('returns generated text when the request succeeds', () async {
      final client = _clientReturning(200, _answer('Hello from RentEasy AI!'));

      expect(await _ask(client), 'Hello from RentEasy AI!');
    });

    test('joins several text parts and trims the result', () async {
      final client = _clientReturning(
        200,
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': '  Part one. '},
                  {'text': 'Part two.  '},
                ],
              },
            },
          ],
        }),
      );

      expect(await _ask(client), 'Part one. Part two.');
    });

    test('parses a structured reply and card layout', () async {
      Map<String, dynamic>? sent;
      final client = GeminiClient(
        apiKey: 'k',
        model: 'm',
        client: MockClient((request) async {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            _answer(
              jsonEncode({
                'reply': 'There is one unpaid invoice.',
                'layout': {
                  'title': 'Unpaid invoices',
                  'intro': '1 invoice needs payment',
                  'icon': 'finance',
                  'cards': [
                    {
                      'title': 'INV-100',
                      'subtitle': 'ABC 1234',
                      'detail': 'Balance RM120',
                      'trailing': 'Unpaid',
                      'tone': 'warning',
                      'is_money': false,
                      'money_amount': 0,
                      'entity_type': 'invoice',
                      'entity_key': 'INV-100',
                    },
                  ],
                },
              }),
            ),
            200,
          );
        }),
      );

      final reply = await client.generateStructuredReply(
        message: 'Show unpaid invoices',
        vehicleContext: '[]',
      );

      expect(reply.reply, 'There is one unpaid invoice.');
      expect(reply.layout?.title, 'Unpaid invoices');
      expect(reply.layout?.cards, hasLength(1));
      expect(reply.layout?.cards.single.entityType, 'invoice');
      expect(reply.layout?.cards.single.entityKey, 'INV-100');
      final generationConfig =
          sent!['generationConfig'] as Map<String, dynamic>;
      expect(generationConfig['responseMimeType'], 'application/json');
    });

    group('errors', () {
      test('returns 503 when the API key or model is not set', () async {
        final noKey = GeminiClient(
          apiKey: '',
          model: 'm',
          client: MockClient((_) async => http.Response('', 200)),
        );
        final noModel = GeminiClient(
          apiKey: 'k',
          model: '',
          client: MockClient((_) async => http.Response('', 200)),
        );

        await expectLater(_ask(noKey), _throwsStatus(503));
        await expectLater(_ask(noModel), _throwsStatus(503));
      });

      test('maps a provider 429 to status 429', () async {
        await expectLater(_ask(_clientReturning(429)), _throwsStatus(429));
      });

      test('maps other provider failures to 502', () async {
        await expectLater(_ask(_clientReturning(500)), _throwsStatus(502));
        await expectLater(_ask(_clientReturning(503)), _throwsStatus(502));
      });

      test('does not leak the provider response body', () async {
        final client = _clientReturning(500, 'SECRET-DETAIL-FROM-PROVIDER');

        await expectLater(
          _ask(client),
          throwsA(
            isA<AiBackendException>().having(
              (e) => '${e.message} $e',
              'text',
              isNot(contains('SECRET-DETAIL-FROM-PROVIDER')),
            ),
          ),
        );
      });

      test('maps a timeout to status 504', () async {
        final slow = GeminiClient(
          apiKey: 'k',
          model: 'm',
          timeout: const Duration(milliseconds: 10),
          client: MockClient((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return http.Response(_answer('late'), 200);
          }),
        );

        await expectLater(_ask(slow), _throwsStatus(504));
      });

      test('maps a network failure to 502', () async {
        final offline = GeminiClient(
          apiKey: 'k',
          model: 'm',
          client: MockClient((_) async {
            throw http.ClientException('no network');
          }),
        );

        await expectLater(_ask(offline), _throwsStatus(502));
      });

      test('maps a blocked or empty answer to 502', () async {
        // No candidates at all (for example blocked by safety filters).
        await expectLater(
          _ask(_clientReturning(200, jsonEncode({'candidates': <Object>[]}))),
          _throwsStatus(502),
        );
        // A candidate without any text.
        await expectLater(
          _ask(_clientReturning(200, _answer('   '))),
          _throwsStatus(502),
        );
        // A candidate without content.
        await expectLater(
          _ask(
            _clientReturning(
              200,
              jsonEncode({
                'candidates': [
                  {'finishReason': 'SAFETY'},
                ],
              }),
            ),
          ),
          _throwsStatus(502),
        );
      });

      test('maps an unreadable response to 502', () async {
        await expectLater(
          _ask(_clientReturning(200, 'this is not json')),
          _throwsStatus(502),
        );
        await expectLater(
          _ask(
            _clientReturning(
              200,
              jsonEncode(<String>['unexpected']),
            ),
          ),
          _throwsStatus(502),
        );
      });

      test('makes only one request, even when it fails', () async {
        var calls = 0;
        final client = GeminiClient(
          apiKey: 'k',
          model: 'm',
          client: MockClient((_) async {
            calls++;
            return http.Response('', 429);
          }),
        );

        await expectLater(_ask(client), _throwsStatus(429));
        expect(calls, 1); // retrying is the app's job
      });
    });

    group('request', () {
      test('sends the key in a header, never in the URL', () async {
        http.Request? sent;
        final client = GeminiClient(
          apiKey: 'test-key',
          model: 'test-model',
          client: MockClient((request) async {
            sent = request;
            return http.Response(_answer('ok'), 200);
          }),
        );

        await _ask(client);

        expect(sent!.headers['x-goog-api-key'], 'test-key');
        expect(sent!.url.toString(), isNot(contains('test-key')));
        expect(sent!.url.path, contains('test-model:generateContent'));
      });

      test('sends the history with the role names Gemini expects', () async {
        Map<String, dynamic>? sent;
        final client = GeminiClient(
          apiKey: 'k',
          model: 'm',
          client: MockClient((request) async {
            sent = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(_answer('ok'), 200);
          }),
        );

        await client.generateReply(
          message: 'second',
          vehicleContext: '[]',
          history: const [
            ChatTurn(role: 'user', text: 'first'),
            ChatTurn(role: 'assistant', text: 'answer'),
          ],
        );

        final contents = sent!['contents'] as List<dynamic>;
        expect(contents.length, 3);
        expect((contents[0] as Map)['role'], 'user');
        expect((contents[1] as Map)['role'], 'model');

        final last = contents.last as Map<String, dynamic>;
        expect(last['role'], 'user');
        expect(((last['parts'] as List).first as Map)['text'], 'second');
      });

      test('puts the fleet data in the system instruction', () async {
        Map<String, dynamic>? sent;
        final client = GeminiClient(
          apiKey: 'k',
          model: 'm',
          client: MockClient((request) async {
            sent = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(_answer('ok'), 200);
          }),
        );

        await client.generateReply(
          message: 'Which cars are free?',
          vehicleContext: '[{"plate":"QAA 1234"}]',
        );

        final instruction = jsonEncode(sent!['systemInstruction']);
        expect(instruction, contains('QAA 1234'));
        // The user's question is a normal message, not part of the rules.
        expect(instruction, isNot(contains('Which cars are free?')));
      });

      test('limits the answer length and keeps it factual', () async {
        Map<String, dynamic>? sent;
        final client = GeminiClient(
          apiKey: 'k',
          model: 'm',
          client: MockClient((request) async {
            sent = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(_answer('ok'), 200);
          }),
        );

        await _ask(client);

        final config = sent!['generationConfig'] as Map<String, dynamic>;
        expect(config['maxOutputTokens'], 500);
        expect(config['temperature'], 0.2);
      });
    });
  });
}
