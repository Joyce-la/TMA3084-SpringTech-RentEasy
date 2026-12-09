import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/maintenance_record.dart';

/// Callback used to retrieve the signed-in user's Firebase ID token.
typedef MaintenanceIdTokenProvider = Future<String?> Function();

/// Safe client-facing error returned by the Maintenance API.
class MaintenanceApiException implements Exception {
  /// Creates an API error with a safe message and optional HTTP status.
  const MaintenanceApiException(this.message, {this.statusCode});

  /// Message suitable for display to the user.
  final String message;

  /// HTTP response status, when the error came from the server.
  final int? statusCode;

  @override
  String toString() => message;
}

/// HTTP client for the authenticated Dart Frog Maintenance endpoints.
class MaintenanceApiClient {
  /// Creates an HTTP client for the configured RentEasy backend.
  MaintenanceApiClient({
    http.Client? client,
    String? baseUrl,
    this.idTokenProvider,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? _defaultBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  /// Optional callback that supplies a Firebase ID token for requests.
  final MaintenanceIdTokenProvider? idTokenProvider;

  static const _configuredBaseUrl = String.fromEnvironment(
    'MAINTENANCE_API_BASE_URL',
  );
  static const _fleetBaseUrl = String.fromEnvironment('FLEET_API_BASE_URL');

  static String get _defaultBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (_fleetBaseUrl.isNotEmpty) return _fleetBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  /// Retrieves and decodes all Maintenance records.
  Future<List<MaintenanceRecord>> getAll() async {
    final data = await _request('GET', '/maintenances');
    if (data is! List) {
      throw const MaintenanceApiException(
        'The maintenance list response is invalid.',
      );
    }
    return data.map((item) => _recordFromJson(_asMap(item))).toList();
  }

  /// Retrieves and decodes one Maintenance record.
  Future<MaintenanceRecord> getById(int id) async {
    final data = await _request('GET', '/maintenances/$id');
    return _recordFromJson(_asMap(data));
  }

  /// Creates a record and returns it with its database-generated ID.
  Future<MaintenanceRecord> create(
    MaintenanceRecord record, {
    required String serviceStatus,
  }) async {
    final data = await _request(
      'POST',
      '/maintenances',
      body: _recordToJson(record, serviceStatus),
    );
    return _recordFromJson(_asMap(data));
  }

  /// Updates an existing record and returns the persisted representation.
  Future<MaintenanceRecord> update(
    MaintenanceRecord record, {
    required String serviceStatus,
  }) async {
    final data = await _request(
      'PUT',
      '/maintenances/${record.maintenanceId}',
      body: _recordToJson(record, serviceStatus),
    );
    return _recordFromJson(_asMap(data));
  }

  /// Deletes a record by database ID.
  Future<void> delete(int id) async {
    await _request('DELETE', '/maintenances/$id');
  }

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    final token = await idTokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    final uri = Uri.parse('${_baseUrl.replaceFirst(RegExp(r'/$'), '')}$path');
    final encodedBody = body == null ? null : jsonEncode(body);
    final http.Response response;
    try {
      response = switch (method) {
        'GET' =>
          await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15)),
        'POST' =>
          await _client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 15)),
        'PUT' =>
          await _client
              .put(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 15)),
        'DELETE' =>
          await _client
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 15)),
        _ => throw ArgumentError.value(method, 'method'),
      };
    } on TimeoutException {
      throw const MaintenanceApiException(
        'The Maintenance server did not respond in time.',
      );
    } on http.ClientException {
      throw const MaintenanceApiException(
        'Could not connect to the Maintenance server.',
      );
    } on SocketException {
      throw const MaintenanceApiException(
        'Could not connect to the Maintenance server.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw const MaintenanceApiException(
          'The maintenance server returned an invalid response.',
        );
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['message']?.toString()
          : null;
      throw MaintenanceApiException(
        message ?? 'Maintenance request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw const MaintenanceApiException(
        'The maintenance server response is invalid.',
      );
    }
    return decoded['data'];
  }

  Map<String, Object?> _recordToJson(
    MaintenanceRecord record,
    String serviceStatus,
  ) => {
    'vehicle_id': record.vehicleId,
    'service_category': record.category.name,
    'service_type': record.serviceType,
    'start_date': _dateOnly(record.startDate),
    'end_date': _dateOnly(record.endDate),
    'completed_date': record.completedDate == null
        ? null
        : _dateOnly(record.completedDate!),
    'service_status': _databaseStatus(serviceStatus),
    'cost': record.cost,
    'workshop_name': record.workshop,
    'description': record.description,
  };

  MaintenanceRecord _recordFromJson(Map<String, dynamic> json) {
    final startDate = _parseDate(json['start_date']);
    if (startDate == null) {
      throw const MaintenanceApiException(
        'A maintenance record is missing its start date.',
      );
    }
    final rawCategory = json['service_category']?.toString();
    final category = _category(rawCategory, json['service_type']?.toString());
    final rawStatus = json['service_status']?.toString();
    final status = switch (rawStatus) {
      'done' => MaintenanceRecordStatus.completed,
      'in_progress' => MaintenanceRecordStatus.inProgress,
      'overdue' || 'scheduled' => MaintenanceRecordStatus.scheduled,
      _ => throw MaintenanceApiException(
        'Unknown maintenance status: $rawStatus.',
      ),
    };
    final rawCost = json['cost'];
    final cost = rawCost is num
        ? rawCost.toDouble()
        : double.tryParse('$rawCost');
    if (cost == null || !cost.isFinite) {
      throw const MaintenanceApiException(
        'A maintenance record has an invalid cost.',
      );
    }

    return MaintenanceRecord(
      maintenanceId:
          _toInt(json['maintenance_id']) ??
          (throw const MaintenanceApiException(
            'A maintenance record is missing its ID.',
          )),
      vehicleId:
          _toInt(json['vehicle_id']) ??
          (throw const MaintenanceApiException(
            'A maintenance record is missing its vehicle.',
          )),
      category: category,
      serviceType: json['service_type']?.toString() ?? '',
      startDate: startDate,
      endDate: _parseDate(json['end_date']) ?? startDate,
      completedDate: _parseDate(json['completed_date']),
      cost: cost,
      description: json['description']?.toString() ?? '',
      workshop: json['workshop_name']?.toString() ?? '',
      status: status,
    );
  }

  MaintenanceCategory _category(String? value, String? serviceType) {
    // The API may return either enum values (preventiveUpkeep / roadTax)
    // or the human-readable labels already stored in legacy rows
    // ("Preventive upkeep" / "Road tax"). Normalize both forms so existing
    // database records can be displayed without rewriting their values.
    final normalized = value
        ?.trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    switch (normalized) {
      case 'repair':
        return MaintenanceCategory.repair;
      case 'preventiveupkeep':
        return MaintenanceCategory.preventiveUpkeep;
      case 'insurance':
        return MaintenanceCategory.insurance;
      case 'roadtax':
        return MaintenanceCategory.roadTax;
      case null || '':
        final type = serviceType?.toLowerCase() ?? '';
        if (type.contains('insurance') || type.contains('policy')) {
          return MaintenanceCategory.insurance;
        }
        if (type.contains('road tax')) return MaintenanceCategory.roadTax;
        return MaintenanceCategory.repair;
      default:
        throw MaintenanceApiException('Unknown maintenance category: $value.');
    }
  }

  String _databaseStatus(String status) => switch (status) {
    'Done' => 'done',
    'In Progress' => 'in_progress',
    'Overdue' => 'overdue',
    'Scheduled' => 'scheduled',
    _ => throw MaintenanceApiException('Unknown maintenance status: $status.'),
  };

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.tryParse(value.toString());

  static int? _toInt(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => int.tryParse(text),
    _ => null,
  };

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const MaintenanceApiException(
      'The maintenance server returned invalid data.',
    );
  }
}
