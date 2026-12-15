import 'dart:convert';
import 'dart:io';

import 'package:backend/core/auth/auth_middleware.dart';
import 'package:backend/features/ai_assistant/chat_request.dart';
import 'package:backend/features/ai_assistant/gemini_client.dart';
import 'package:backend/features/ai_assistant/rate_limiter.dart';
import 'package:dart_frog/dart_frog.dart';

/// Builds the error body shared by every failure response.
Response _error(int status, String message) => Response.json(
  statusCode: status,
  body: {'success': false, 'message': message},
);

/// Handles POST /assistant/chat requests.
///
/// The Firebase ID token is already checked by the authentication
/// middleware. The order below matters:
///
/// 1. Validate the body (400), so a bad request never uses up quota.
/// 2. Apply the per-user daily limit (429).
/// 3. Ask Gemini and return `{success, data: {reply}}`.
///
/// Gemini failures are turned into 429, 503, 504 or 502 by [GeminiClient];
/// anything unexpected becomes a generic 500 without internal details.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response.json(
      statusCode: 405,
      headers: {'Allow': 'POST'},
      body: {'success': false, 'message': 'Method not allowed.'},
    );
  }

  final Object? json;
  try {
    json = await context.request.json();
  } on FormatException {
    return _error(400, 'Invalid JSON request body.');
  }

  // Not a JSON object, empty or too long: 400 (not 500).
  final request = ChatRequest.tryParse(json);
  if (request == null) {
    return _error(400, 'A message of 1 to 1000 characters is required.');
  }

  final uid = context.read<AuthUser>().uid;
  if (!context.read<RateLimiter>().allow(uid)) {
    return _error(429, 'Daily AI request limit reached.');
  }

  try {
    final reply = await context.read<GeminiClient>().generateStructuredReply(
      message: request.message,
      history: request.history,
      vehicleContext: request.vehicles.isEmpty
          ? 'No vehicle data was provided.'
          : jsonEncode(request.vehicles),
      reportContext: request.reports.isEmpty
          ? 'No report data was provided.'
          : jsonEncode(request.reports),
      paymentContext: jsonEncode({
        'invoices': request.payments,
        'deposits': request.deposits,
      }),
    );
    return Response.json(
      body: {
        'success': true,
        'data': reply.toJson(),
      },
    );
  } on AiBackendException catch (e) {
    return _error(e.statusCode, e.message);
  } catch (error, stackTrace) {
    // Logged on the server only; the app gets no internal details.
    stderr.writeln('AI Assistant error: $error\n$stackTrace');
    return _error(500, 'Unable to process your AI Assistant request.');
  }
}
