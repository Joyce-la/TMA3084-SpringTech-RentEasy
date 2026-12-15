import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef ApiIdTokenProvider = Future<String?> Function();

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Shared HTTP client for backend APIs that use the standard response envelope.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl, this.idTokenProvider})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? _defaultBaseUrl;

  final http.Client _client;
  final String _baseUrl;
  final ApiIdTokenProvider? idTokenProvider;

  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  // Fleet is configured with its own URL in some app builds. Reports and
  // Payments use this shared client, so honor that same backend URL when the
  // common API_BASE_URL has not been supplied.
  static const _fleetBaseUrl = String.fromEnvironment('FLEET_API_BASE_URL');
  static const _maintenanceBaseUrl = String.fromEnvironment(
    'MAINTENANCE_API_BASE_URL',
  );

  static String get _defaultBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (_fleetBaseUrl.isNotEmpty) return _fleetBaseUrl;
    if (_maintenanceBaseUrl.isNotEmpty) return _maintenanceBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  Future<Object?> get(
    String path, {
    Duration timeout = const Duration(seconds: 15),
  }) => request('GET', path, timeout: timeout);

  Future<Object?> post(
    String path, {
    required Map<String, Object?> body,
    Duration timeout = const Duration(seconds: 15),
  }) => request('POST', path, body: body, timeout: timeout);

  Future<Object?> put(
    String path, {
    required Map<String, Object?> body,
    Duration timeout = const Duration(seconds: 15),
  }) => request('PUT', path, body: body, timeout: timeout);

  Future<Object?> delete(
    String path, {
    Duration timeout = const Duration(seconds: 15),
  }) => request('DELETE', path, timeout: timeout);

  Future<Object?> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    final token = await idTokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    final uri = Uri.parse('${_baseUrl.replaceFirst(RegExp(r'/$'), '')}$path');
    final encodedBody = body == null ? null : jsonEncode(body);
    final response = switch (method) {
      'GET' => await _client.get(uri, headers: headers).timeout(timeout),
      'POST' =>
        await _client
            .post(uri, headers: headers, body: encodedBody)
            .timeout(timeout),
      'PUT' =>
        await _client
            .put(uri, headers: headers, body: encodedBody)
            .timeout(timeout),
      'DELETE' => await _client.delete(uri, headers: headers).timeout(timeout),
      _ => throw ArgumentError.value(method, 'method'),
    };

    final Object? decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      throw const ApiException('The API returned invalid JSON.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['message']?.toString()
          : null;
      throw ApiException(
        message ?? 'API request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw const ApiException('The API response is invalid.');
    }
    return decoded['data'];
  }

  void close() => _client.close();
}
