import 'dart:async';
import 'dart:convert';

import 'package:backend/core/config.dart';
import 'package:backend/features/ai_assistant/prompt.dart';
import 'package:http/http.dart' as http;

/// Handles requests to the Gemini API.
class GeminiClient {
  /// Creates a Gemini API client.
  GeminiClient({
    http.Client? client,
  }) : _client = client ?? http.Client();

  final http.Client _client;

  /// Sends a message to Gemini and returns its text response.
  Future<String> generateReply({
    required String message,
    required String vehicleContext,
  }) async {
    if (AppConfig.geminiApiKey.isEmpty) {
      throw StateError('Gemini API key is not configured.');
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/${AppConfig.geminiModel}:generateContent',
    );

    final prompt = AssistantPrompt.build(
      vehicleContext: vehicleContext,
    );

    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': AppConfig.geminiApiKey,
          },
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': prompt},
              ],
            },
            'contents': [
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
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception(
        'Gemini API request failed: ${response.statusCode}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final candidates = data['candidates'] as List<dynamic>?;

    if (candidates == null || candidates.isEmpty) {
      throw StateError('Gemini returned an empty response.');
    }

    final firstCandidate = candidates.first as Map<String, dynamic>;

    final content = firstCandidate['content'] as Map<String, dynamic>?;

    final parts = content?['parts'] as List<dynamic>?;

    if (parts == null || parts.isEmpty) {
      throw StateError('Gemini response contains no text.');
    }

    final replyParts = <String>[];

    for (final part in parts) {
      final typedPart = part as Map<String, dynamic>;
      final text = typedPart['text'];

      if (text is String) {
        replyParts.add(text);
      }
    }

    final reply = replyParts.join().trim();

    if (reply.isEmpty) {
      throw StateError('Gemini returned an empty text response.');
    }

    return reply;
  }

  /// Releases the underlying HTTP client.
  void close() {
    _client.close();
  }
}
