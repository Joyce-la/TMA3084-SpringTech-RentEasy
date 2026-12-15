import 'dart:async';
import 'dart:convert';

import 'package:backend/core/config.dart';
import 'package:backend/features/ai_assistant/assistant_data_tools.dart';
import 'package:backend/features/ai_assistant/assistant_reply.dart';
import 'package:backend/features/ai_assistant/prompt.dart';
import 'package:http/http.dart' as http;

/// One earlier chat message. [role] is "user" or "assistant".
class ChatTurn {
  /// Creates a chat message.
  const ChatTurn({required this.role, required this.text});

  /// Who wrote the message: "user" or "assistant".
  final String role;

  /// The message text.
  final String text;
}

/// A failure the route turns into an HTTP status for the app.
class AiBackendException implements Exception {
  /// Creates an exception with the [statusCode] the app should receive.
  const AiBackendException(this.message, {this.statusCode = 502});

  /// A safe message to show to the app. Never contains provider details.
  final String message;

  /// HTTP status returned to the app.
  final int statusCode;

  @override
  String toString() => 'AiBackendException($statusCode): $message';
}

/// Handles requests to the Gemini API.
///
/// Makes one request per call. The app retries once, so retrying here too
/// would multiply the number of calls and the waiting time.
class GeminiClient {
  /// Creates a Gemini API client.
  GeminiClient({
    http.Client? client,
    String? apiKey,
    String? model,
    AssistantDataTools dataTools = const AssistantDataTools(),
    Duration timeout = const Duration(seconds: 12),
  }) : _client = client ?? http.Client(),
       _apiKey = apiKey ?? AppConfig.geminiApiKey,
       _model = model ?? AppConfig.geminiModel,
       _dataTools = dataTools,
       _timeout = timeout;

  final http.Client _client;
  final String _apiKey;
  final String _model;
  final AssistantDataTools _dataTools;
  final Duration _timeout;

  static const _replySchema = <String, Object?>{
    'type': 'object',
    'properties': {
      'reply': {'type': 'string'},
      'layout': {
        'type': 'object',
        'properties': {
          'title': {'type': 'string'},
          'intro': {'type': 'string'},
          'icon': {
            'type': 'string',
            'enum': [
              'sparkles',
              'car',
              'maintenance',
              'insurance',
              'warning',
              'finance',
              'report',
            ],
          },
          'cards': {
            'type': 'array',
            'items': {
              'type': 'object',
              'properties': {
                'title': {'type': 'string'},
                'subtitle': {'type': 'string'},
                'detail': {'type': 'string'},
                'trailing': {'type': 'string'},
                'tone': {
                  'type': 'string',
                  'enum': ['neutral', 'info', 'success', 'warning', 'error'],
                },
                'is_money': {'type': 'boolean'},
                'money_amount': {'type': 'number'},
                'entity_type': {
                  'type': 'string',
                  'enum': ['none', 'vehicle', 'invoice', 'payment', 'deposit'],
                },
                'entity_key': {'type': 'string'},
              },
              'required': [
                'title',
                'subtitle',
                'detail',
                'trailing',
                'tone',
                'is_money',
                'money_amount',
                'entity_type',
                'entity_key',
              ],
            },
          },
        },
        'required': ['title', 'intro', 'icon', 'cards'],
      },
    },
    'required': ['reply', 'layout'],
  };

  /// Sends a message to Gemini and returns its text response.
  ///
  /// Throws [AiBackendException] with the status the app should receive:
  /// 503 not configured, 429 quota, 504 timeout, 502 any other failure.
  Future<String> generateReply({
    required String message,
    required String vehicleContext,
    String reportContext = 'No report data was provided.',
    String paymentContext = 'No payment or deposit data was provided.',
    List<ChatTurn> history = const [],
  }) async => (await generateStructuredReply(
    message: message,
    vehicleContext: vehicleContext,
    reportContext: reportContext,
    paymentContext: paymentContext,
    history: history,
  )).reply;

  /// Sends a message to Gemini and parses its optional card presentation.
  Future<AssistantReply> generateStructuredReply({
    required String message,
    required String vehicleContext,
    String reportContext = 'No report data was provided.',
    String paymentContext = 'No payment or deposit data was provided.',
    List<ChatTurn> history = const [],
  }) async {
    if (_apiKey.isEmpty || _model.isEmpty) {
      throw const AiBackendException(
        'AI is not configured.',
        statusCode: 503,
      );
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$_model:generateContent',
    );

    final contents = <Map<String, Object?>>[
      for (final turn in history)
        {
          'role': turn.role == 'user' ? 'user' : 'model',
          'parts': [
            {'text': turn.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': message},
        ],
      },
    ];
    for (var toolTurn = 0; toolTurn < 3; toolTurn++) {
      final requestBody = jsonEncode({
        'systemInstruction': {
          'parts': [
            {
              'text': AssistantPrompt.build(
                vehicleContext: vehicleContext,
                reportContext: reportContext,
                paymentContext: paymentContext,
              ),
            },
          ],
        },
        'contents': contents,
        'tools': [
          {'functionDeclarations': AssistantDataTools.declarations},
        ],
        'toolConfig': {
          'functionCallingConfig': {'mode': toolTurn == 2 ? 'NONE' : 'AUTO'},
        },
        'generationConfig': {
          'temperature': 0.2,
          'maxOutputTokens': 500,
          'responseMimeType': 'application/json',
          'responseJsonSchema': _replySchema,
        },
      });

      final response = await _send(uri, requestBody);
      final modelContent = _candidateContent(response.body);
      final calls = _functionCalls(modelContent);
      if (calls.isNotEmpty && toolTurn < 2) {
        contents.add({'role': 'model', 'parts': modelContent['parts'] as List});
        for (final call in calls.take(3)) {
          final name = call['name'];
          final result = name is String
              ? await _dataTools.execute(name, call['args'])
              : {'error': 'Invalid function call.'};
          contents.add({
            'role': 'user',
            'parts': [
              {
                'functionResponse': {
                  'name': name,
                  'response': result,
                },
              },
            ],
          });
        }
        continue;
      }
      if (calls.isNotEmpty) {
        throw const AiBackendException(
          'The AI could not complete the request.',
        );
      }
      return AssistantReply.fromModelOutput(_extractText(response.body));
    }

    throw const AiBackendException('The AI could not complete the request.');
  }

  Future<http.Response> _send(Uri uri, String requestBody) async {
    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': _apiKey,
            },
            body: requestBody,
          )
          .timeout(_timeout);
      if (response.statusCode == 429) {
        throw const AiBackendException(
          'AI quota exceeded.',
          statusCode: 429,
        );
      }
      if (response.statusCode != 200) {
        throw AiBackendException(
          'The AI provider returned ${response.statusCode}.',
        );
      }
      return response;
    } on TimeoutException {
      throw const AiBackendException(
        'The AI provider timed out.',
        statusCode: 504,
      );
    } on http.ClientException {
      throw const AiBackendException('Cannot reach the AI provider.');
    }
  }

  Map<String, dynamic> _candidateContent(String body) {
    final Object? data;
    try {
      data = jsonDecode(body);
    } on FormatException {
      throw const AiBackendException(
        'The AI provider sent an invalid reply.',
      );
    }
    final candidates = data is Map ? data['candidates'] : null;
    final content =
        candidates is List && candidates.isNotEmpty && candidates.first is Map
        ? (candidates.first as Map)['content']
        : null;
    if (content is! Map) {
      throw const AiBackendException('The answer was blocked or empty.');
    }
    return Map<String, dynamic>.from(content);
  }

  List<Map<String, dynamic>> _functionCalls(
    Map<String, dynamic> content,
  ) {
    final parts = content['parts'];
    if (parts is! List) return const [];
    return [
      for (final part in parts)
        if (part is Map && part['functionCall'] is Map)
          Map<String, dynamic>.from(part['functionCall'] as Map),
    ];
  }

  /// Reads the answer text, or throws if it was blocked or malformed.
  String _extractText(String body) {
    const blocked = AiBackendException('The answer was blocked or empty.');

    final Object? data;
    try {
      data = jsonDecode(body);
    } on FormatException {
      throw const AiBackendException('The AI provider sent an invalid reply.');
    }

    final candidates = data is Map ? data['candidates'] : null;
    if (candidates is! List || candidates.isEmpty) throw blocked;

    final first = candidates.first;
    final content = first is Map ? first['content'] : null;
    final parts = content is Map ? content['parts'] : null;
    if (parts is! List) throw blocked;

    final text = parts
        .whereType<Map<dynamic, dynamic>>()
        .map((part) => part['text'])
        .whereType<String>()
        .join()
        .trim();
    if (text.isEmpty) throw blocked;

    return text;
  }

  /// Releases the underlying HTTP client.
  void close() {
    _client.close();
  }
}
