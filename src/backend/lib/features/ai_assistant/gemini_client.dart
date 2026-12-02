import 'dart:async';
import 'dart:convert';

import 'package:backend/core/config.dart';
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
    Duration timeout = const Duration(seconds: 12),
  }) : _client = client ?? http.Client(),
       _apiKey = apiKey ?? AppConfig.geminiApiKey,
       _model = model ?? AppConfig.geminiModel,
       _timeout = timeout;

  final http.Client _client;
  final String _apiKey;
  final String _model;
  final Duration _timeout;

  /// Sends a message to Gemini and returns its text response.
  ///
  /// Throws [AiBackendException] with the status the app should receive:
  /// 503 not configured, 429 quota, 504 timeout, 502 any other failure.
  Future<String> generateReply({
    required String message,
    required String vehicleContext,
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

    final requestBody = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': AssistantPrompt.build(vehicleContext: vehicleContext)},
        ],
      },
      'contents': [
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
      ],
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': 500,
      },
    });

    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': _apiKey,
            },
            body: requestBody,
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const AiBackendException(
        'The AI provider timed out.',
        statusCode: 504,
      );
    } on http.ClientException {
      throw const AiBackendException('Cannot reach the AI provider.');
    }

    if (response.statusCode == 429) {
      throw const AiBackendException('AI quota exceeded.', statusCode: 429);
    }
    if (response.statusCode != 200) {
      // The provider's response body is not included: it may echo the
      // request, which contains fleet data.
      throw AiBackendException(
        'The AI provider returned ${response.statusCode}.',
      );
    }

    return _extractText(response.body);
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
